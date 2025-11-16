import AppKit
import SwiftUI
import Combine

final class StatusBarController: NSObject, MenuBuilderDelegate {
    private let statusItem: NSStatusItem
    private let menuBuilder = MenuBuilder()
    private let launcher = CommandLauncher()

    private let store: ShuttleConfigStore
    private var editorWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    init(store: ShuttleConfigStore) {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.store = store
        super.init()
        menuBuilder.delegate = self
        configureStatusItem()

        // Подписка на изменения конфига: при загрузке/сохранении перестраиваем меню
        store.$config
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.rebuildMenu()
            }
            .store(in: &cancellables)

        // Первичная сборка
        rebuildMenu()
    }

    private func configureStatusItem() {
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "globe", accessibilityDescription: nil)
            button.image?.isTemplate = true
        }
    }

    func rebuildMenu() {
        let config = store.config
        NSLog("[StatusBarController] rebuildMenu hosts.count=\(config.hosts.count)")
        let menu = menuBuilder.buildMenu(from: config)
        statusItem.menu = menu
    }

    // MARK: - MenuBuilderDelegate

    func didSelectHost(_ host: HostItem, in config: ShuttleConfig) {
        let term = TerminalKind.from(config.terminal)
        let openIn = OpenInKind.from(config.openIn)
        launcher.launch(cmd: host.cmd, terminal: term, openIn: openIn)
    }

    func didSelectReload() {
        store.load()
        // rebuildMenu вызовется автоматически через подписку на $config
    }

    func didSelectEdit() {
        showEditorWindow()
    }

    func didSelectQuit() {
        NSApp.terminate(nil)
    }

    // MARK: - Editor window

    private func showEditorWindow() {
        if let editorWindow, editorWindow.isVisible {
            editorWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let view = ConfigEditorView(store: store)
        let hosting = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hosting)
        window.title = "ShuttleSwift Config Editor"
        window.setContentSize(NSSize(width: 720, height: 560))
        window.styleMask = NSWindow.StyleMask([.titled, .closable, .miniaturizable, .resizable])
        window.isReleasedWhenClosed = false

        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification,
                                               object: window,
                                               queue: .main) { [weak self] _ in
            self?.editorWindow = nil
        }

        self.editorWindow = window

        // Отложенный показ, чтобы не попасть в layout-проход
        DispatchQueue.main.async {
            window.center()
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
