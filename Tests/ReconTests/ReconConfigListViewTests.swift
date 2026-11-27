import Testing
@testable import Recon

// MARK: - Config list search

@Test @MainActor func searchMatchesRawKeyAndCamelCaseName() {
    let sut = ReconConfigListView()
    let key = WellFormedKey.boolFlag

    #expect(sut.matches(key, searchText: "bool_fl"))
    #expect(sut.matches(key, searchText: "boolFl"))
    #expect(sut.matches(key, searchText: "BOOLFLAG"))
    #expect(sut.matches(key, searchText: "intFlag") == false)
}
