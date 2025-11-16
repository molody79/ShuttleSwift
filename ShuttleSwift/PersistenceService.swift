//
//  PersistenceService.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Foundation

protocol PersistenceServiceProtocol {
    func save<T: Codable>(key: String, value: T)
    func load<T: Codable>(key: String, as type: T.Type) -> T?
    func remove(key: String)
}

final class PersistenceService: PersistenceServiceProtocol {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func save<T: Codable>(key: String, value: T) {
        if T.self is String.Type {
            defaults.set(value as? String, forKey: key)
            return
        }
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    func load<T: Codable>(key: String, as type: T.Type) -> T? {
        if T.self is String.Type {
            return defaults.string(forKey: key) as? T
        }
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    func remove(key: String) {
        defaults.removeObject(forKey: key)
    }
}
