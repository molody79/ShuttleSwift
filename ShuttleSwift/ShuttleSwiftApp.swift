//
//  ShuttleSwiftApp.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import SwiftUI

@main
struct ShuttleSwiftApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
        }
    }
}

struct SettingsView: View {
    @StateObject private var store = ShuttleConfigStore()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ShuttleSwift Settings").font(.title3).bold()

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Config path:")
                TextField("~/ShuttleSwift.json", text: $store.currentPath)
                    .textFieldStyle(.roundedBorder)
                    .frame(minWidth: 360)
                Button("Choose…") { store.choosePathWithPanel() }
                Button("Reveal") { store.revealInFinder() }
                Button("Create empty") { store.createEmptyIfMissing() }
            }

            HStack(spacing: 12) {
                Button("Reload") { store.load() }
                if let err = store.loadError {
                    Text("Load error: \(err)").foregroundColor(.red)
                }
            }

            Spacer()
            Text("Редактировать содержимое можно через пункт меню в статус-баре: “Edit Config…”.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(width: 560, height: 220)
        .onAppear { store.load() }
    }
}
