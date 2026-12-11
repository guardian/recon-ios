import Foundation
import Observation

@MainActor
@Observable
class ReconConfigListViewModel {

    let recon: Recon

    var selectedProvider: String
    var searchText: String = ""
    private(set) var overridesVersion: Int = 0
    private(set) var displayedKeys: [any ReconConfigKey] = []

    var provider: (any ReconRemoteConfigProvider)? {
        recon.remoteConfigProviders.first(where: { $0.title == selectedProvider })
    }

    var providerTitles: [String] {
        Array(Set(recon.remoteConfigProviders.map { $0.title })).sorted()
    }

    init(recon: Recon = .shared) {
        self.recon = recon
        self.selectedProvider = recon.remoteConfigProviders.first?.title ?? ""
    }

    func refreshOrder() {
        displayedKeys = sortedKeys(matching: searchText)
    }

    func refreshProvider() async {
        await provider?.refresh()
        overridesVersion += 1
        refreshOrder()
    }

    func removeOverride(for key: any ReconConfigKey) {
        provider?.removeOverride(for: key, in: recon)
        overridesVersion += 1
    }

    /// Filters the selected provider's keys by `searchText`, then orders overridden keys first
    /// and the rest alphabetically by raw key. Returns `[]` if there is no selected provider.
    func sortedKeys(matching searchText: String) -> [any ReconConfigKey] {
        guard let provider else {
            return []
        }

        let keys = provider.allKeys
        let filtered = searchText.isEmpty
            ? keys
            : keys.filter { matches($0, searchText: searchText) }

        // Prefer overriden flags to appear at the top, and then sort by Alphabetical order.
        return filtered.sorted { lhs, rhs in
            let lhsOverridden = provider.isOverridden(for: lhs, in: recon)
            let rhsOverridden = provider.isOverridden(for: rhs, in: recon)
            if lhsOverridden != rhsOverridden {
                return lhsOverridden
            }
            return lhs.rawKey < rhs.rawKey
        }
    }

    /// Matches the search text against both the raw key and its camelCase in-code name, ignoring case.
    func matches(_ key: any ReconConfigKey, searchText: String) -> Bool {
        key.rawKey.localizedCaseInsensitiveContains(searchText)
        || key.caseName.localizedCaseInsensitiveContains(searchText)
    }
}
