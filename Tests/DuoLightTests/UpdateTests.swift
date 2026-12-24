import Foundation
import Testing
@testable import DuoLightCore

/// Reads made-up answers: the tests never go online.
struct UpdateTests {
    private func read(_ tag: String, installed: String = "0.1.0", status: Int = 200) -> UpdateStatus {
        .read(status: status, data: Data(#"{"tag_name":"\#(tag)"}"#.utf8), installed: installed)
    }

    @Test func sameVersion() {
        #expect(read("v0.1.0") == .latest)
        #expect(read("v1.0", installed: "1.0.0") == .latest)
    }

    @Test func newerVersion() {
        #expect(read("v0.10.0", installed: "0.9.1") == .available("v0.10.0"))
    }

    @Test func aLocalBuildMayBeAhead() {
        #expect(read("v0.1.0", installed: "0.2.0") == .latest)
    }

    @Test func noReleases() {
        #expect(read("", status: 404) == .noReleases)
    }

    @Test func nonsenseIsNotAnUpdate() {
        #expect(read("nightly") == .failed)
        #expect(read("v9", status: 403) == .failed)
    }
}
