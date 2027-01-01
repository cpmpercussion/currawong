// SPDX-License-Identifier: Apache-2.0

import IAX2Kit
import XCTest

@testable import Currawong

/// The translation between the library's `AppAuthTokenSource` (IAX-14) and the
/// app's own sign-in: `AllStarLinkPortalLogin` and `PortalLoginFailure.init(_:)`.
///
/// It imports `IAX2Kit` because the adapter's whole job is to name a library
/// type and turn it into an app one. No request is made (AU-5).
@MainActor
final class PortalLoginAdapterTests: XCTestCase {
    private struct StubSource: AppAuthTokenSource {
        let answer: @Sendable (String, String, UUID) throws -> AppAuthToken

        func token(
            callsign: String, password: String, clientID: UUID
        ) async throws -> AppAuthToken {
            try answer(callsign, password, clientID)
        }
    }

    /// What comes back is what the call presents: the token unaltered, then the
    /// callsign it was issued to.
    func testASignInPassesEverythingThroughAndReturnsWhatTheCallPresents() async throws {
        let clientID = UUID()
        let login = AllStarLinkPortalLogin(
            clientID: clientID,
            source: StubSource { callsign, password, id in
                XCTAssertEqual(callsign, "VK1XYZ")
                XCTAssertEqual(password, "portal-password")
                XCTAssertEqual(id, clientID)
                return AppAuthToken("0a1b2c3d")
            })

        let presented = try await login.callToken(callsign: "VK1XYZ", password: "portal-password")

        XCTAssertEqual(presented, "0a1b2c3d/VK1XYZ")
    }

    func testEveryLibraryErrorIsTranslatedAndSaysSomething() async {
        let cases: [(AppAuthError, PortalLoginFailure)] = [
            (.refused, .refused),
            (.invalidCallsign, .unusableCallsign),
            (.rateLimited, .tooManyAttempts),
            (.requestNotUnderstood, .endpointChanged),
            (.insecureEndpoint(scheme: "http"), .endpointChanged),
            (.malformedResponse("14 bytes"), .unreachable("14 bytes")),
            (.requestFailed("timed out"), .unreachable("timed out")),
        ]
        for (error, expected) in cases {
            let login = AllStarLinkPortalLogin(
                clientID: UUID(), source: StubSource { _, _, _ in throw error })
            do {
                _ = try await login.callToken(callsign: "VK1XYZ", password: "portal-password")
                XCTFail("expected \(error) to be translated, not swallowed")
            } catch {
                XCTAssertEqual(error as? PortalLoginFailure, expected)
                XCTAssertFalse(expected.description.isEmpty)
            }
        }
    }

    /// Only a refusal asks for the password again; for the rest, retyping it
    /// would not help.
    func testOnlyARefusalAsksForThePasswordAgain() {
        XCTAssertTrue(PortalLoginFailure.refused.wantsPasswordAgain)
        for failure in [
            PortalLoginFailure.unusableCallsign, .tooManyAttempts, .endpointChanged,
            .unreachable("timed out"),
        ] {
            XCTAssertFalse(failure.wantsPasswordAgain)
        }
    }

    // MARK: - The wiring

    /// The app ships with signing in switched on.
    func testTheShippingWiringCanLogIn() {
        let root = CompositionRoot(
            audio: FakeAudioIO(),
            settingsStore: InMemorySettingsStore(),
            secretStore: InMemorySecretStore())

        XCTAssertTrue(root.portalLogin.isAvailable)
    }

    /// And withholding it is still meaningful, which is what a preview or a test
    /// with no business talking to allstarlink.org uses.
    func testALoginCanStillBeWithheld() {
        let root = CompositionRoot(
            audio: FakeAudioIO(),
            settingsStore: InMemorySettingsStore(),
            secretStore: InMemorySecretStore(),
            portalLogin: nil)

        XCTAssertFalse(root.portalLogin.isAvailable)
    }
}
