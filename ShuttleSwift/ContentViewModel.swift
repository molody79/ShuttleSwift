//
//  ContentViewModel.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Foundation
import Combine

final class ContentViewModel: ObservableObject {
    @Published var title: String = "Hello, world!"
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let appState: AppState
    private var cancellables = Set<AnyCancellable>()

    init(appState: AppState) {
        self.appState = appState

        // Пример реакции на глобальное состояние
        appState.$isOnline
            .receive(on: RunLoop.main)
            .sink { [weak self] online in
                guard let self else { return }
                if !online {
                    self.errorMessage = "Offline mode"
                } else {
                    self.errorMessage = nil
                }
            }
            .store(in: &cancellables)
    }

    func loadGreeting() {
        guard appState.isOnline else {
            self.errorMessage = "No internet connection"
            return
        }
        isLoading = true
        errorMessage = nil

        appState.api.fetchGreeting { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isLoading = false
                switch result {
                case .success(let greeting):
                    self.title = greeting
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func saveLastGreeting() {
        appState.persistence.save(key: "lastGreeting", value: title)
    }

    func loadLastGreeting() {
        if let value: String = appState.persistence.load(key: "lastGreeting", as: String.self) {
            title = value
        }
    }
}
