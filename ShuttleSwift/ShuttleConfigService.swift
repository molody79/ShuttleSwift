//
//  ShuttleConfigService.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Foundation

final class ShuttleConfigService {
    struct Paths {
        static let defaultConfigPath = ("~/ShuttleSwift.json" as NSString).expandingTildeInPath
    }

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.userInfo = [:]
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }()

    func expandTilde(_ path: String) -> String {
        (path as NSString).expandingTildeInPath
    }

    func fileExists(at path: String) -> Bool {
        FileManager.default.fileExists(atPath: path)
    }

    // MARK: - Public API with logging

    func loadConfig(from path: String?) throws -> ShuttleConfig {
        let resolved = expandTilde(path ?? Paths.defaultConfigPath)
        let url = URL(fileURLWithPath: resolved)

        NSLog("[ShuttleConfigService] loadConfig: resolvedPath=\(resolved)")
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: resolved, isDirectory: &isDir)
        NSLog("[ShuttleConfigService] exists=\(exists) isDir=\(isDir.boolValue)")

        do {
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            let cfg = try decoder.decode(ShuttleConfig.self, from: data)
            NSLog("[ShuttleConfigService] loadConfig: success (bytes=\(data.count))")
            return cfg
        } catch {
            NSLog("[ShuttleConfigService] loadConfig: ERROR \(error.localizedDescription)")
            throw error
        }
    }

    func saveConfig(_ config: ShuttleConfig, to path: String?) throws {
        let resolved = expandTilde(path ?? Paths.defaultConfigPath)
        let url = URL(fileURLWithPath: resolved)
        NSLog("[ShuttleConfigService] saveConfig: resolvedPath=\(resolved)")

        do {
            try ensureParentDirectory(for: url)
            let data = try encoder.encode(config)
            try data.write(to: url, options: .atomic)
            NSLog("[ShuttleConfigService] saveConfig: success (bytes=\(data.count))")
        } catch {
            NSLog("[ShuttleConfigService] saveConfig: ERROR \(error.localizedDescription)")
            throw error
        }
    }

    func ensureConfigExists(at path: String?) throws {
        let resolved = expandTilde(path ?? Paths.defaultConfigPath)
        let url = URL(fileURLWithPath: resolved)
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: resolved, isDirectory: &isDir)
        NSLog("[ShuttleConfigService] ensureConfigExists: path=\(resolved) exists=\(exists) isDir=\(isDir.boolValue)")

        if !exists {
            do {
                try ensureParentDirectory(for: url)
                try saveConfig(.empty, to: resolved)
                NSLog("[ShuttleConfigService] ensureConfigExists: created empty config")
            } catch {
                NSLog("[ShuttleConfigService] ensureConfigExists: ERROR \(error.localizedDescription)")
                throw error
            }
        }
    }

    // MARK: - Helpers

    private func ensureParentDirectory(for url: URL) throws {
        let dir = url.deletingLastPathComponent()
        var isDir: ObjCBool = false
        if !FileManager.default.fileExists(atPath: dir.path, isDirectory: &isDir) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            NSLog("[ShuttleConfigService] ensureParentDirectory: created \(dir.path)")
        }
    }
}
