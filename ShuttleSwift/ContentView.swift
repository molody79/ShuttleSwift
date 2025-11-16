//
//  ContentView.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel: ContentViewModel

    init() {
        // В поповере получим реальный AppState из Environment в onAppear
        _viewModel = StateObject(wrappedValue: ContentViewModel(appState: AppState()))
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "globe")
                    .imageScale(.large)
                    .foregroundStyle(.tint)
                Text(viewModel.title)
                    .font(.headline)
                Spacer()
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 8) {
                Button("Load") { viewModel.loadGreeting() }
                Button("Save") { viewModel.saveLastGreeting() }
                Button("Restore") { viewModel.loadLastGreeting() }
                Spacer()
                Toggle("Online", isOn: $appState.isOnline)
                    .labelsHidden()
            }
        }
        .padding(12)
        .frame(width: 300)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(AppState())
    }
}
