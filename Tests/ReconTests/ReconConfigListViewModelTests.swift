import Testing
@testable import Recon

@Suite(.serialized)
@MainActor
final class ReconConfigListViewModelTests {
    private let recon = Recon.shared
    private let provider = SortingProvider()
    private let sut: ReconConfigListViewModel

    init() async {
        await recon.addRemoteConfigProvider(provider)
        let sut = ReconConfigListViewModel()
        sut.selectedProvider = provider.title
        self.sut = sut
    }

    isolated deinit {
        for key in SortingKey.allCases {
            provider.removeOverride(for: key, in: recon)
        }
        recon.remoteConfigProviders.removeAll {
            $0.title == provider.title
        }
    }

    // MARK: - search matches

    @Test func searchMatchesRawKeyAndCamelCaseName() {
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

    private func sortedRawKeys(matching searchText: String = "") -> [String] {
        sut.sortedKeys(matching: searchText).map(\.rawKey)
    }

    @Test func sortsAlphabeticallyByRawKey() {
        #expect(sortedRawKeys() == ["apple_flag", "banana_flag", "cherry_flag", "date_flag"])
    }

    @Test func overriddenKeysAppearFirstThenAlphabetical() {
        provider.setOverride(for: SortingKey.dateFlag, value: "1", in: recon)
        provider.setOverride(for: SortingKey.bananaFlag, value: "1", in: recon)
        #expect(sortedRawKeys() == ["banana_flag", "date_flag", "apple_flag", "cherry_flag"])
    }

    @Test func filtersByRawKey() {
        #expect(sortedRawKeys(matching: "banana_flag") == ["banana_flag"])
    }

    @Test func filtersByCamelCaseName() {
        #expect(sortedRawKeys(matching: "cherryFlag") == ["cherry_flag"])
    }

    @Test func noMatchReturnsEmpty() {
        #expect(sortedRawKeys(matching: "no_match").isEmpty)
    }

    @Test func unknownProviderReturnsEmpty() {
        sut.selectedProvider = "DoesNotExist"
        #expect(sortedRawKeys().isEmpty)
    }
}

// MARK: - Helpers

private enum SortingKey: String, CaseIterable, ReconConfigKey {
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
