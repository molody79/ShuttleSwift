//
//  MenuBuilder.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import AppKit
import Foundation

protocol MenuBuilderDelegate: AnyObject {
    func didSelectHost(_ host: HostItem, in config: ShuttleConfig)
    func didSelectReload()
    func didSelectEdit()
    func didSelectQuit()
}

final class MenuBuilder {
    weak var delegate: MenuBuilderDelegate?

    func buildMenu(from config: ShuttleConfig) -> NSMenu {
        let menu = NSMenu()
        // Корневые узлы
        for node in config.hosts {
            menu.addItem(buildItem(from: node, config: config))
        }

        // Разделитель и служебные пункты
        menu.addItem(NSMenuItem.separator())
        let reload = NSMenuItem(title: "Reload Config", action: #selector(reloadAction), keyEquivalent: "r")
        reload.target = self
        menu.addItem(reload)

        let edit = NSMenuItem(title: "Edit Config…", action: #selector(editAction), keyEquivalent: ",")
        edit.target = self
        menu.addItem(edit)

        menu.addItem(NSMenuItem.separator())
        let quit = NSMenuItem(title: "Quit", action: #selector(quitAction), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        return menu
    }

    private func buildItem(from node: HostNode, config: ShuttleConfig) -> NSMenuItem {
        switch node {
        case .host(let host):
            let item = NSMenuItem(title: host.name, action: #selector(hostAction(_:)), keyEquivalent: "")
            item.target = self
            // Сохраняем HostItem в representedObject для последующего вызова
            item.representedObject = HostActionContext(host: host, config: config)
            return item

        case .group(let name, let children):
            let submenu = NSMenu()
            for child in children {
                submenu.addItem(buildItem(from: child, config: config))
            }
            let groupItem = NSMenuItem(title: name, action: nil, keyEquivalent: "")
            groupItem.submenu = submenu
            return groupItem
        }
    }

    @objc private func hostAction(_ sender: NSMenuItem) {
        guard let ctx = sender.representedObject as? HostActionContext else { return }
        delegate?.didSelectHost(ctx.host, in: ctx.config)
    }

    @objc private func reloadAction() {
        delegate?.didSelectReload()
    }

    @objc private func editAction() {
        delegate?.didSelectEdit()
    }

    @objc private func quitAction() {
        delegate?.didSelectQuit()
    }

    private struct HostActionContext {
        let host: HostItem
        let config: ShuttleConfig
    }
}
