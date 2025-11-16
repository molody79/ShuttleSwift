//
//  AppState.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Foundation
import Combine

final class AppState: ObservableObject {
    // Пример глобального состояния
    @Published var isOnline: Bool = true

    // Сервисы, доступные по всему приложению
    let api: APIServiceProtocol
    let persistence: PersistenceServiceProtocol

    private var cancellables = Set<AnyCancellable>()

    init(api: APIServiceProtocol = APIService(),
         persistence: PersistenceServiceProtocol = PersistenceService()) {
        self.api = api
        self.persistence = persistence

        // Пример: реакция на изменения (можно удалить/заменить)
        $isOnline
            .sink { _ in }
            .store(in: &cancellables)
    }
}
