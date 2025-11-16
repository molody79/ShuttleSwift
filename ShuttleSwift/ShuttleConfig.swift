//
//  ShuttleConfig.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Foundation

// Корневая модель Shuttle-конфига
struct ShuttleConfig: Codable, Equatable {
    var comments: [String]? // "_comments" в исходном файле
    var editor: String?
    var launchAtLogin: Bool?
    var terminal: String? // "Terminal.app" | "iTerm2"
    var iTermVersion: String?
    var defaultTheme: String?
    var openIn: String? // "tab" | "window"
    var showSSHConfigHosts: Bool?
    var sshConfigIgnoreHosts: [String]?
    var sshConfigIgnoreKeywords: [String]?
    var hosts: [HostNode]

    enum CodingKeys: String, CodingKey {
        case comments = "_comments"
        case editor
        case launchAtLogin = "launch_at_login"
        case terminal
        case iTermVersion = "iTerm_version"
        case defaultTheme = "default_theme"
        case openIn = "open_in"
        case showSSHConfigHosts = "show_ssh_config_hosts"
        case sshConfigIgnoreHosts = "ssh_config_ignore_hosts"
        case sshConfigIgnoreKeywords = "ssh_config_ignore_keywords"
        case hosts
    }

    static let empty = ShuttleConfig(
        comments: nil,
        editor: "default",
        launchAtLogin: false,
        terminal: "Terminal.app",
        iTermVersion: nil,
        defaultTheme: nil,
        openIn: "tab",
        showSSHConfigHosts: false,
        sshConfigIgnoreHosts: [],
        sshConfigIgnoreKeywords: [],
        hosts: []
    )
}

// Узел дерева hosts: либо хост (leaf), либо группа (со списком детей)
enum HostNode: Equatable {
    case host(HostItem)
    case group(name: String, children: [HostNode])
}

extension HostNode {
    var hostItem: HostItem {
        get {
            guard case .host(let item) = self else { fatalError("Not a .host") }
            return item
        }
        set {
            self = .host(newValue)
        }
    }

    var groupName: String {
        get {
            guard case .group(let name, _) = self else { fatalError("Not a .group") }
            return name
        }
        set {
            if case .group(_, let children) = self {
                self = .group(name: newValue, children: children)
            }
        }
    }

    var groupChildren: [HostNode] {
        get {
            guard case .group(_, let children) = self else { fatalError("Not a .group") }
            return children
        }
        set {
            if case .group(let name, _) = self {
                self = .group(name: name, children: newValue)
            }
        }
    }
}


extension HostNode: Codable {
    private enum CodingKeys: CodingKey {}

    // Декодируем элемент массива hosts:
    // 1) Если объект содержит ключи "cmd"/"name" — это HostItem
    // 2) Иначе трактуем как { "GroupName": [ ...nodes... ] }
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        // Попробуем как HostItem
        if let host = try? container.decode(HostItem.self) {
            self = .host(host)
            return
        }

        // Попробуем как словарь группа -> массив
        if let dict = try? container.decode([String: [HostNode]].self),
           let (name, children) = dict.first {
            self = .group(name: name, children: children)
            return
        }

        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "HostNode must be either HostItem or {GroupName: [HostNode]}"
        )
    }

    // Кодируем обратно в исходный формат
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .host(let host):
            try container.encode(host)
        case .group(let name, let children):
            try container.encode([name: children])
        }
    }
}

// Листовой хост с командой
struct HostItem: Codable, Equatable, Identifiable {
    var id: UUID = UUID()
    var cmd: String
    var name: String
    var title: String?
    var theme: String?

    enum CodingKeys: String, CodingKey {
        case cmd, name, title, theme
    }

    // Сохраняем id только в памяти (для SwiftUI Identifiable),
    // при декодировании генерируем новый.
    init(cmd: String, name: String, title: String? = nil, theme: String? = nil) {
        self.cmd = cmd
        self.name = name
        self.title = title
        self.theme = theme
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.cmd = try c.decode(String.self, forKey: .cmd)
        self.name = try c.decode(String.self, forKey: .name)
        self.title = try c.decodeIfPresent(String.self, forKey: .title)
        self.theme = try c.decodeIfPresent(String.self, forKey: .theme)
        self.id = UUID()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(cmd, forKey: .cmd)
        try c.encode(name, forKey: .name)
        try c.encodeIfPresent(title, forKey: .title)
        try c.encodeIfPresent(theme, forKey: .theme)
    }
}
