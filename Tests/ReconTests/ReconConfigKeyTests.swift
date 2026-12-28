import Testing
@testable import Recon

// MARK: - caseName

private struct RawKey: ReconConfigKey {
    let rawKey: String
    var defaultValue: ReconConfigValue { "" }
    var expectedType: ReconConfigValueType { .string }
}

@Test(arguments: [
    ("some_expired_flag", "someExpiredFlag"), // snake_case to camelCase
    ("flag", "flag"), // no change #1
    ("camelCase", "camelCase"), // no change #2
    ("_leading", "leading"), // leading underscore
    ("trailing_", "trailing"), // trailing underscore
    ("double__underscore", "doubleUnderscore"), // double underscore
    ("", ""), // empty string
])
func caseNameConvertsSnakeCaseToCamelCase(rawKey: String, expected: String) {
    #expect(RawKey(rawKey: rawKey).caseName == expected)
}
