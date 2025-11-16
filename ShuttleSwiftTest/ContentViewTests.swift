//
//  ContentViewTests.swift
//  ShuttleSwiftTests
//
//  Created by Oleg on 16.11.2025.
//

import XCTest
@testable import ShuttleSwift

final class ContentViewTests: XCTestCase {

    func testViewModelLoadsGreeting() {
        let api = MockAPIService()
        let persistence = PersistenceService()
        let appState = AppState(api: api, persistence: persistence)
        let vm = ContentViewModel(appState: appState)

        let exp = expectation(description: "Greeting loaded")
        api.resultToReturn = .success("Hi!")
        vm.loadGreeting()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            XCTAssertEqual(vm.title, "Hi!")
            XCTAssertNil(vm.errorMessage)
            exp.fulfill()
        }

        wait(for: [exp], timeout: 2.0)
    }

    func testOfflineShowsError() {
        let api = MockAPIService()
        let persistence = PersistenceService()
        let appState = AppState(api: api, persistence: persistence)
        appState.isOnline = false
        let vm = ContentViewModel(appState: appState)

        vm.loadGreeting()
        XCTAssertEqual(vm.errorMessage, "No internet connection")
    }
}

private final class MockAPIService: APIServiceProtocol {
    var resultToReturn: Result<String, Error> = .success("Mock")

    func fetchGreeting(completion: @escaping (Result<String, Error>) -> Void) {
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) {
            completion(self.resultToReturn)
        }
    }
}
