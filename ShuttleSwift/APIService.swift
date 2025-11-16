//
//  APIService.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Foundation

protocol APIServiceProtocol {
    func fetchGreeting(completion: @escaping (Result<String, Error>) -> Void)
}

enum APIServiceError: Error {
    case invalidResponse
}

final class APIService: APIServiceProtocol {
    func fetchGreeting(completion: @escaping (Result<String, Error>) -> Void) {
        // Имитируем сетевой вызов с задержкой
        let delay = DispatchTime.now() + .milliseconds(600)
        DispatchQueue.global().asyncAfter(deadline: delay) {
            // Успешный ответ
            completion(.success("Hello from API!"))
        }
    }
}
