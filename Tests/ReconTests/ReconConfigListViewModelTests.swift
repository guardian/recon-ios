import Foundation
import Testing
@testable import Recon

@MainActor
struct ReconConfigListViewModelTests {

    /// Builds a view model backed by an isolated `Recon` (own UserDefaults suite),
    /// so tests never touch `Recon.shared` and are safe to run in any order or in parallel.
    private func makeSUT(
        overridden: [SortingKey] = [],
        searchText: String = ""
    ) -> ReconConfigListViewModel {
        let suiteName = "ReconConfigListViewModelTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let provider = SortingProvider()
        let recon = Recon(defaults: defaults, providers: [provider])
        for key in overridden {
            recon.addOverride(provider: provider, key: key, value: "overriddenValue")
        }

        let sut = ReconConfigListViewModel(recon: recon)
        sut.searchText = searchText
        return sut
    }

    private func sortedRawKeys(_ sut: ReconConfigListViewModel) -> [String] {
        sut.sortedKeys(matching: sut.searchText).map(\.rawKey)
    }

    // MARK: - search matches

    @Test func searchMatchesRawKeyAndCamelCaseName() {
        let sut = makeSUT()
        let key = SortingKey.appleFlag

        // start of key
        #expect(sut.matches(key, searchText: "apple"))
        #expect(sut.matches(key, searchText: "Apple"))
        #expect(sut.matches(key, searchText: "aPpLe"))
        #expect(sut.matches(key, searchText: "APPLE"))

        // end of key
        #expect(sut.matches(key, searchText: "flag"))
        #expect(sut.matches(key, searchText: "Flag"))
        #expect(sut.matches(key, searchText: "fLaG"))
        #expect(sut.matches(key, searchText: "FLAG"))

        // whole key
        #expect(sut.matches(key, searchText: "apple_flag"))
        #expect(sut.matches(key, searchText: "appleFlag"))
        #expect(sut.matches(key, searchText: "APPLEFLAG"))

        // different key
        #expect(sut.matches(key, searchText: "banana_flag") == false)
        #expect(sut.matches(key, searchText: "bananaFlag") == false)
    }

    // MARK: - sorted keys

    @Test func sortsAlphabeticallyByRawKey() {
        let sut = makeSUT()
        #expect(sortedRawKeys(sut) == ["apple_flag", "banana_flag", "cherry_flag", "date_flag"])
    }

    @Test func overriddenKeysAppearFirstThenAlphabetical() {
        let sut = makeSUT(overridden: [.dateFlag, .bananaFlag])
        #expect(sortedRawKeys(sut) == ["banana_flag", "date_flag", "apple_flag", "cherry_flag"])
    }

    @Test func filteringKeepsOverriddenKeysFirst() {
        let sut = makeSUT(overridden: [.dateFlag, .bananaFlag], searchText: "_flag")
        #expect(sortedRawKeys(sut) == ["banana_flag", "date_flag", "apple_flag", "cherry_flag"])
    }

    @Test func filtersByRawKey() {
        let sut = makeSUT(searchText: "banana_flag")
        #expect(sortedRawKeys(sut) == ["banana_flag"])
    }

    @Test func filtersByCamelCaseName() {
        let sut = makeSUT(searchText: "cherryFlag")
        #expect(sortedRawKeys(sut) == ["cherry_flag"])
    }

    @Test func noMatchReturnsEmpty() {
        let sut = makeSUT(searchText: "no_match")
        #expect(sortedRawKeys(sut).isEmpty)
    }

    @Test func unknownProviderReturnsEmpty() {
        let sut = makeSUT()
        sut.selectedProvider = "DoesNotExist"
        #expect(sut.sortedKeys(matching: "").isEmpty)
    }

    @Test func removeOverrideAffectsOnlyItsOwnRecon() {
        let sut = makeSUT(overridden: [.dateFlag])
        sut.removeOverride(for: SortingKey.dateFlag)
        #expect(sortedRawKeys(sut) == ["apple_flag", "banana_flag", "cherry_flag", "date_flag"])
    }
}

// MARK: - Helpers

private enum SortingKey: String, CaseIterable, Hashable, ReconConfigKey {
    // Note: purposefully not in alphabetical order
    case cherryFlag = "cherry_flag"
    case appleFlag = "apple_flag"
    case dateFlag = "date_flag"
    case bananaFlag = "banana_flag"

    var defaultValue: ReconConfigValue { "defaultValue" }
    var expectedType: ReconConfigValueType { .string }
}

private struct SortingProvider: ReconRemoteConfigProvider {
    let title = "SortingProvider"

    func refresh() async {}

    func providerValue(for key: SortingKey) -> ReconConfigValue {
        key.defaultValue
    }

    func providerSource(for key: SortingKey) -> ReconConfigSource {
        .local
    }
}
