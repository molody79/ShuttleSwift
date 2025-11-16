//
//  AppDelegate.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Cocoa
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = ShuttleConfigStore()
    private var statusController: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSLog("[AppDelegate] applicationDidFinishLaunching")
        NSLog("[AppDelegate] currentPath (before load): \(store.currentPath)")

        // 1) Загружаем конфиг с сохранённого пути/букмарка
        NSLog("[AppDelegate] calling store.load()")
        store.load()

        // 2) Создаём статус-бар контроллер; он подпишется на изменения и сам перестроит меню
        NSLog("[AppDelegate] creating StatusBarController")
        let controller = StatusBarController(store: store)
        self.statusController = controller

        // 3) На всякий случай — явный rebuild после небольшой задержки
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            NSLog("[AppDelegate] forcing rebuildMenu after initial load")
            controller.rebuildMenu()
        }
    }
}
