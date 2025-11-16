//
//  ConfigEditorView.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import SwiftUI
import Combine
import AppKit

// MARK: - Store

final class ShuttleConfigStore: ObservableObject {
    @Published var config: ShuttleConfig = .empty
    @Published var loadError: String?
    @Published var saveError: String?
    @Published var currentPath: String {
        didSet {
            UserDefaults.standard.set(currentPath, forKey: "ShuttleConfigPath")
            NSLog("[ShuttleConfigStore] currentPath didSet -> \(currentPath)")
        }
    }

    private let service = ShuttleConfigService()

    // Храним security-scoped bookmark (если был выбран через NSOpenPanel)
    private var bookmarkData: Data? {
        get { UserDefaults.standard.data(forKey: "ShuttleConfigBookmark") }
        set {
            if let newValue = newValue {
                UserDefaults.standard.set(newValue, forKey: "ShuttleConfigBookmark")
                NSLog("[ShuttleConfigStore] bookmarkData saved")
            } else {
                UserDefaults.standard.removeObject(forKey: "ShuttleConfigBookmark")
                NSLog("[ShuttleConfigStore] bookmarkData cleared")
            }
        }
    }

    init() {
        let stored = UserDefaults.standard.string(forKey: "ShuttleConfigPath")
        if let stored, !stored.isEmpty {
            currentPath = stored
        } else {
            currentPath = ShuttleConfigService.Paths.defaultConfigPath
        }
        NSLog("[ShuttleConfigStore] init currentPath=\(currentPath)")
    }

    func load() {
        NSLog("[ShuttleConfigStore] load() begin, currentPath=\(currentPath)")
        accessConfigURL { url in
            do {
                // ensure file exists
                try ensureExists(at: url)
                let data = try Data(contentsOf: url, options: .mappedIfSafe)
                let cfg = try JSONDecoder().decode(ShuttleConfig.self, from: data)
                DispatchQueue.main.async {
                    self.config = cfg
                    self.loadError = nil
                    NSLog("[ShuttleConfigStore] load() success, bytes=\(data.count), hosts=\(cfg.hosts.count)")
                }
            } catch {
                DispatchQueue.main.async {
                    self.loadError = error.localizedDescription
                    NSLog("[ShuttleConfigStore] load() ERROR: \(error.localizedDescription)")
                }
            }
        }
    }

    func save() {
        NSLog("[ShuttleConfigStore] save() begin, currentPath=\(currentPath)")
        accessConfigURL { url in
            do {
                try ensureParentDirectory(for: url)
                let data = try JSONEncoder.prettySorted.encode(self.config)
                try data.write(to: url, options: .atomic)
                DispatchQueue.main.async {
                    self.saveError = nil
                    NSLog("[ShuttleConfigStore] save() success, bytes=\(data.count)")
                }
            } catch {
                DispatchQueue.main.async {
                    self.saveError = error.localizedDescription
                    NSLog("[ShuttleConfigStore] save() ERROR: \(error.localizedDescription)")
                }
            }
        }
    }

    func choosePathWithPanel() {
        let panel = NSOpenPanel()
        panel.allowedFileTypes = ["json"]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.title = "Choose Shuttle config (JSON)"
        if panel.runModal() == .OK, let url = panel.url {
            // Сохраняем строковый путь
            currentPath = url.path
            NSLog("[ShuttleConfigStore] choosePathWithPanel -> \(currentPath)")
            // Пытаемся сохранить security-scoped bookmark (на случай Sandbox/защищённых папок)
            do {
                let data = try url.bookmarkData(options: .withSecurityScope,
                                                includingResourceValuesForKeys: nil,
                                                relativeTo: nil)
                bookmarkData = data
            } catch {
                // Не критично, просто лог
                NSLog("[ShuttleConfigStore] Bookmark save error: \(error.localizedDescription)")
                bookmarkData = nil
            }
            load()
        }
    }

    func revealInFinder() {
        resolveConfigURL { url in
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }

    func createEmptyIfMissing() {
        NSLog("[ShuttleConfigStore] createEmptyIfMissing")
        accessConfigURL { url in
            do {
                if !FileManager.default.fileExists(atPath: url.path) {
                    try ensureParentDirectory(for: url)
                    let data = try JSONEncoder.prettySorted.encode(ShuttleConfig.empty)
                    try data.write(to: url, options: .atomic)
                    NSLog("[ShuttleConfigStore] createEmptyIfMissing created file at \(url.path)")
                }
                DispatchQueue.main.async {
                    self.load()
                }
            } catch {
                DispatchQueue.main.async {
                    self.loadError = error.localizedDescription
                    NSLog("[ShuttleConfigStore] createEmptyIfMissing ERROR: \(error.localizedDescription)")
                }
            }
        }
    }

    // MARK: - URL resolving + security scope

    private func resolveConfigURL(_ block: (URL) -> Void) {
        let path = service.expandTilde(currentPath)
        let url = URL(fileURLWithPath: path)
        NSLog("[ShuttleConfigStore] resolveConfigURL -> \(url.path)")
        block(url)
    }

    private func accessConfigURL(_ block: (URL) -> Void) {
        // Если есть bookmark — используем его
        if let data = bookmarkData {
            var stale = false
            do {
                let url = try URL(resolvingBookmarkData: data,
                                  options: [.withSecurityScope],
                                  relativeTo: nil,
                                  bookmarkDataIsStale: &stale)
                let ok = url.startAccessingSecurityScopedResource()
                NSLog("[ShuttleConfigStore] access via bookmark (ok=\(ok), stale=\(stale)) url=\(url.path)")
                defer {
                    if ok { url.stopAccessingSecurityScopedResource() }
                }
                if stale {
                    // Пересохранили свежий bookmark
                    let newData = try url.bookmarkData(options: .withSecurityScope,
                                                       includingResourceValuesForKeys: nil,
                                                       relativeTo: nil)
                    bookmarkData = newData
                    NSLog("[ShuttleConfigStore] bookmark refreshed")
                }
                block(url)
                return
            } catch {
                NSLog("[ShuttleConfigStore] Bookmark resolve error: \(error.localizedDescription)")
                // Падаем обратно на обычный путь
            }
        }
        // Fallback — обычный путь
        resolveConfigURL(block)
    }

    // MARK: - FS helpers

    private func ensureExists(at url: URL) throws {
        if !FileManager.default.fileExists(atPath: url.path) {
            try ensureParentDirectory(for: url)
            let data = try JSONEncoder.prettySorted.encode(ShuttleConfig.empty)
            try data.write(to: url, options: .atomic)
            NSLog("[ShuttleConfigStore] ensureExists created file at \(url.path)")
        }
    }

    private func ensureParentDirectory(for url: URL) throws {
        let dir = url.deletingLastPathComponent()
        var isDir: ObjCBool = false
        if !FileManager.default.fileExists(atPath: dir.path, isDirectory: &isDir) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            NSLog("[ShuttleConfigStore] ensureParentDirectory created \(dir.path)")
        }
    }
}

// Удобные пресеты для JSONEncoder
private extension JSONEncoder {
    static var prettySorted: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }
}

// MARK: - Editor Screen

struct ConfigEditorView: View {
    @ObservedObject var store: ShuttleConfigStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            settingsHeader

            Divider()

            HStack {
                Text("Hosts")
                    .font(.headline)
                Spacer()
                Menu("Add") {
                    Button("Host at root") { addHost(at: &store.config.hosts) }
                    Button("Group at root") { addGroup(at: &store.config.hosts) }
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(store.config.hosts.indices, id: \.self) { idx in
                        NodeEditor(node: $store.config.hosts[idx])
                    }
                }
                .padding(.vertical, 4)
            }

            HStack {
                if let err = store.loadError {
                    Text("Load error: \(err)").foregroundColor(.red)
                }
                if let err = store.saveError {
                    Text("Save error: \(err)").foregroundColor(.red)
                }
                Spacer()
                Button("Reload") {
                    NSLog("[ConfigEditorView] Reload tapped")
                    store.load()
                }
                Button("Save") {
                    NSLog("[ConfigEditorView] Save tapped")
                    store.save()
                }
                .keyboardShortcut("s", modifiers: [.command])
            }
        }
        .padding(12)
        .frame(minWidth: 700, minHeight: 560)
        .onAppear {
            NSLog("[ConfigEditorView] onAppear -> calling store.load()")
            store.load()
        }
    }

    private var settingsHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Configuration").font(.title3).bold()

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Config path:")
                TextField("~/ShuttleSwift.json", text: $store.currentPath)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 420)
                Button("Choose…") {
                    NSLog("[ConfigEditorView] Choose… tapped")
                    store.choosePathWithPanel()
                }
                Button("Reveal") {
                    NSLog("[ConfigEditorView] Reveal tapped")
                    store.revealInFinder()
                }
                Button("Create empty") {
                    NSLog("[ConfigEditorView] Create empty tapped")
                    store.createEmptyIfMissing()
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("editor:")
                    TextField("default", text: Binding(
                        get: { store.config.editor ?? "" },
                        set: { store.config.editor = $0.isEmpty ? nil : $0 }
                    ))
                    .frame(minWidth: 200)
                }
                Toggle("launch_at_login", isOn: Binding(
                    get: { store.config.launchAtLogin ?? false },
                    set: { store.config.launchAtLogin = $0 }
                ))
                HStack {
                    Text("terminal:")
                    Picker("", selection: Binding(
                        get: { store.config.terminal ?? "Terminal.app" },
                        set: { store.config.terminal = $0 }
                    )) {
                        Text("Terminal.app").tag("Terminal.app")
                        Text("iTerm2").tag("iTerm2")
                    }
                    .pickerStyle(.segmented)
                    Text("open_in:")
                    Picker("", selection: Binding(
                        get: { store.config.openIn ?? "tab" },
                        set: { store.config.openIn = $0 }
                    )) {
                        Text("tab").tag("tab")
                        Text("window").tag("window")
                    }
                    .pickerStyle(.segmented)
                }
                HStack {
                    Text("default_theme:")
                    TextField("", text: Binding(
                        get: { store.config.defaultTheme ?? "" },
                        set: { store.config.defaultTheme = $0.isEmpty ? nil : $0 }
                    ))
                    .frame(minWidth: 200)
                    Text("iTerm_version:")
                    TextField("", text: Binding(
                        get: { store.config.iTermVersion ?? "" },
                        set: { store.config.iTermVersion = $0.isEmpty ? nil : $0 }
                    ))
                    .frame(minWidth: 120)
                }
            }
        }
    }

    private func addHost(at array: inout [HostNode]) {
        let new = HostItem(cmd: "ssh user@host", name: "New Host", title: nil)
        array.append(.host(new))
    }

    private func addGroup(at array: inout [HostNode]) {
        array.append(.group(name: "New Group", children: []))
    }
}

// Редактор одного узла (host или группа)
private struct NodeEditor: View {
    @Binding var node: HostNode

    var body: some View {
        switch node {
        case .host:
            HostEditor(host: $node.hostItem)

        case .group:
            GroupEditor(
                name: $node.groupName,
                children: $node.groupChildren
            )
        }
    }
}

private struct HostEditor: View {
    @Binding var host: HostItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Host:").font(.subheadline).bold()
                TextField("name", text: $host.name)
                Spacer()
                Button(role: .destructive, action: { deleteSelf() }) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
            }
            TextField("cmd", text: $host.cmd)
            HStack {
                TextField("title (optional)", text: Binding(
                    get: { host.title ?? "" },
                    set: { host.title = $0.isEmpty ? nil : $0 }
                ))
                TextField("theme (optional)", text: Binding(
                    get: { host.theme ?? "" },
                    set: { host.theme = $0.isEmpty ? nil : $0 }
                ))
            }
            Divider()
        }
    }

    private func deleteSelf() {
        // Удаление узла делается в родителе; здесь можно послать нотификацию/не реализовывать
        // Для простоты оставим как есть; удалять будем через GroupEditor.
    }
}

private struct GroupEditor: View {
    @Binding var name: String
    @Binding var children: [HostNode]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Group:").font(.subheadline).bold()
                TextField("name", text: $name)
                Spacer()
                Button(role: .destructive, action: { /* удаление в родителе */ }) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                Menu("Add") {
                    Button("Host") { addHost() }
                    Button("Group") { addGroup() }
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(children.indices, id: \.self) { idx in
                    NodeEditor(node: $children[idx])
                }
                .onDeleteCommand {
                    // Удаление по клавише delete — можно реализовать через FocusState и selection
                }
            }
            Divider()
        }
    }

    private func addHost() {
        children.append(.host(.init(cmd: "ssh user@host", name: "New Host")))
    }

    private func addGroup() {
        children.append(.group(name: "New Group", children: []))
    }
}
