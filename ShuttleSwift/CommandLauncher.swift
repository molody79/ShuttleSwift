//
//  CommandLauncher.swift
//  ShuttleSwift
//
//  Created by Oleg on 16.11.2025.
//

import Foundation
import AppKit

enum TerminalKind: String {
    case terminalApp = "Terminal.app"
    case iTerm2 = "iTerm2"

    static func from(_ s: String?) -> TerminalKind {
        if let s, s.caseInsensitiveCompare("iTerm2") == .orderedSame {
            return .iTerm2
        }
        return .terminalApp
    }
}

enum OpenInKind: String {
    case tab
    case window

    static func from(_ s: String?) -> OpenInKind {
        if let s, s.caseInsensitiveCompare("window") == .orderedSame {
            return .window
        }
        return .tab
    }
}

final class CommandLauncher {

    func launch(cmd: String, terminal: TerminalKind, openIn: OpenInKind) {
        switch terminal {
        case .terminalApp:
            launchInTerminalApp(cmd: cmd, openIn: openIn)
        case .iTerm2:
            launchIniTerm2(cmd: cmd, openIn: openIn)
        }
    }

    private func launchInTerminalApp(cmd: String, openIn: OpenInKind) {
        let escaped = escapeForAppleScript(cmd)
        let script: String

        switch openIn {
        case .tab:
            script = """
            tell application "Terminal"
                activate
                if (count of windows) = 0 then
                    do script "\(escaped)"
                else
                    tell application "System Events" to tell process "Terminal" to keystroke "t" using command down
                    do script "\(escaped)" in selected tab of front window
                end if
            end tell
            """
        case .window:
            script = """
            tell application "Terminal"
                activate
                do script "\(escaped)"
            end tell
            """
        }

        runAppleScript(source: script)
    }

    private func launchIniTerm2(cmd: String, openIn: OpenInKind) {
        // Пробуем сначала "iTerm2", затем fallback на "iTerm"
        let escaped = escapeForAppleScript(cmd)

        let script_iTerm2_tab = """
        tell application "iTerm2"
            activate
            if (count of windows) = 0 then
                create window with default profile
                tell current session of current window
                    write text "\(escaped)"
                end tell
            else
                tell current window
                    create tab with default profile
                end tell
                tell current session of current window
                    write text "\(escaped)"
                end tell
            end if
        end tell
        """

        let script_iTerm2_window = """
        tell application "iTerm2"
            activate
            if (count of windows) = 0 then
                create window with default profile
            else
                create window with default profile
            end if
            tell current session of current window
                write text "\(escaped)"
            end tell
        end tell
        """

        let script_iTerm_tab_fallback = """
        tell application "iTerm"
            activate
            if (count of windows) = 0 then
                create window with default profile
                tell current session of current window
                    write text "\(escaped)"
                end tell
            else
                tell current window
                    create tab with default profile
                end tell
                tell current session of current window
                    write text "\(escaped)"
                end tell
            end if
        end tell
        """

        let script_iTerm_window_fallback = """
        tell application "iTerm"
            activate
            if (count of windows) = 0 then
                create window with default profile
            else
                create window with default profile
            end if
            tell current session of current window
                write text "\(escaped)"
            end tell
        end tell
        """

        let primary = (openIn == .tab) ? script_iTerm2_tab : script_iTerm2_window
        let fallback = (openIn == .tab) ? script_iTerm_tab_fallback : script_iTerm_window_fallback

        if runAppleScript(source: primary) == false {
            // Попробуем альтернативное имя приложения
            _ = runAppleScript(source: fallback)
        }
    }

    @discardableResult
    private func runAppleScript(source: String) -> Bool {
        guard let script = NSAppleScript(source: source) else {
            NSLog("Failed to create AppleScript")
            return false
        }
        var errorDict: NSDictionary?
        script.executeAndReturnError(&errorDict)
        if let errorDict {
            NSLog("AppleScript error: \(errorDict)")
            return false
        }
        return true
    }

    private func escapeForAppleScript(_ s: String) -> String {
        var out = s.replacingOccurrences(of: "\\", with: "\\\\")
        out = out.replacingOccurrences(of: "\"", with: "\\\"")
        return out
    }
}
