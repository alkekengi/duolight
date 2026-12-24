import Foundation
import Testing

/// Every text in the code exists in every language, with the same placeholders.
struct TranslationTests {
    static let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// One for each folder in Resources: a new language is tested as soon as it is there.
    static let languages = try! FileManager.default.contentsOfDirectory(atPath: root.appending(path: "Resources").path)
        .filter { $0.hasSuffix(".lproj") }.map { String($0.dropLast(6)) }.sorted()

    static let used: Set<String> = {
        var used = Set<String>()
        for folder in ["Sources/DuoLight", "Sources/DuoLightCore"] {
            for file in try! FileManager.default.contentsOfDirectory(at: root.appending(path: folder), includingPropertiesForKeys: nil) {
                let code = try! String(contentsOf: file, encoding: .utf8)
                for match in code.matches(of: /\bL\("((?:[^"\\]|\\\((?:[^()]|\([^()]*\))*\))+)"\)/) {
                    used.insert(String(match.1).replacing(/\\\(Int\([^()]*\)\)/, with: "%lld").replacing(/\\\((?:[^()]|\([^()]*\))*\)/, with: "%@"))
                }
            }
        }
        let controls = try! String(contentsOf: root.appending(path: "Controls/Sources/Controls.swift"), encoding: .utf8)
        return used.union(controls.matches(of: /"([A-Z][^"]*)"/).map { String($0.1) })
    }()

    @Test func textsAreFound() {
        #expect(Self.used.count > 50)
        #expect(Self.languages.contains("en"))
    }

    @Test(arguments: languages) func complete(_ language: String) throws {
        let file = Self.root.appending(path: "Resources/\(language).lproj/Localizable.strings")
        let table = try #require(NSDictionary(contentsOf: file) as? [String: String], "\(language): not a valid strings file")
        #expect(Self.used.subtracting(table.keys).sorted() == [], "\(language): missing")
        #expect(Set(table.keys).subtracting(Self.used).sorted() == [], "\(language): no longer used")
        for (english, translation) in table {
            #expect(!translation.isEmpty, "\(language): “\(english)” is empty")
            #expect(placeholders(translation) == placeholders(english), "\(language): “\(english)” has other placeholders")
        }
    }

    private func placeholders(_ text: String) -> [String] { text.matches(of: /%(@|lld)/).map { String($0.0) } }
}
