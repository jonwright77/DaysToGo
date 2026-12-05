//
//  DeepSeekKeyStore.swift
//  DaysToGo
//
//  Stores the user's DeepSeek API key in the Keychain (never in UserDefaults or iCloud).
//

import Foundation
import Security

extension Notification.Name {
    /// Posted when the DeepSeek API key is saved or removed.
    static let deepSeekAPIKeyDidChange = Notification.Name("deepSeekAPIKeyDidChange")
}

enum DeepSeekKeyStore {
    private static let service = "wright.DaysToGo.deepseek"
    private static let account = "apiKey"

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    /// The stored API key, or nil if none has been saved.
    static var apiKey: String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let key = String(data: data, encoding: .utf8),
              !key.isEmpty else { return nil }
        return key
    }

    static var hasKey: Bool { apiKey != nil }

    /// Saves (or replaces) the API key.
    @discardableResult
    static func save(_ key: String) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return remove() }
        let data = Data(trimmed.utf8)

        let update: [String: Any] = [kSecValueData as String: data]
        var status = SecItemUpdate(baseQuery as CFDictionary, update as CFDictionary)
        if status == errSecItemNotFound {
            var add = baseQuery
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            status = SecItemAdd(add as CFDictionary, nil)
        }
        NotificationCenter.default.post(name: .deepSeekAPIKeyDidChange, object: nil)
        return status == errSecSuccess
    }

    /// Removes the API key.
    @discardableResult
    static func remove() -> Bool {
        let status = SecItemDelete(baseQuery as CFDictionary)
        NotificationCenter.default.post(name: .deepSeekAPIKeyDidChange, object: nil)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    /// The key with all but the last four characters hidden, for display.
    static var maskedKey: String? {
        guard let key = apiKey else { return nil }
        return "••••" + key.suffix(4)
    }
}
