// SPDX-License-Identifier: Apache-2.0

import XCTest

@testable import Currawong

/// APP-11 and APP-53: reaching a node with nothing but an allstarlink.org
/// account, the route AllStarLink used to call Web Transceiver.
///
/// The parameter mapping is the substance here. Four of the five values such
/// a call presents are not what anyone would guess — a shared guest username, a
/// static secret, the start extension instead of the node number, and the node
/// number carried in CALLING NUMBER instead — and every one was established by
/// observation against a live node (IAX-12, `swift-hamvoip/docs/CLI.md` §11.2).
/// Nothing here can be checked against a document, so it is pinned against a
/// test.
///
/// Deliberately no `import IAX2Kit`, as with `CompositionRootTests`:
/// `CompositionRoot.webTransceiverCall` describes the call in the app's own
/// vocabulary so this file stays under the same constraint the app is.
@MainActor
final class WebTransceiverTests: XCTestCase {
    private let vk1xyz = OperatorIdentity(callsign: "VK1XYZ")
    private let token = "0a1b2c3d/VK1XYZ"

    private func wtChannel() -> NodeSettings {
        NodeSettings(
            name: "Guest to 55553",
            host: "node.example.org",
            port: 4569,
            node: "55553",
            allStarAccess: .webTransceiver)
    }

    // MARK: - The channel

    func testWebTransceiverIsAnAllStarLinkRouteAndNotAFourthMode() {
        XCTAssertEqual(RadioMode.allCases.count, 3)
        XCTAssertTrue(wtChannel().usesWebTransceiver)
        XCTAssertEqual(wtChannel().mode, .allStarLink)
    }

    /// The flag cannot mean anything in a mode that has no such route, so a
    /// channel switched to M17 with the access left behind is just an M17
    /// channel.
    func testTheAccessFlagIsIgnoredOutsideAllStarLink() {
        var settings = wtChannel()
        settings.mode = .m17
        XCTAssertFalse(settings.usesWebTransceiver)
    }

    /// The migration: every channel saved before this existed is a node-secret
    /// channel rather than an undecodable one.
    func testAChannelSavedBeforeWebTransceiverDecodesAsNodeSecret() throws {
        let json = """
            {"host":"node.example.org","port":4569,"node":"55553","username":"vk1xyz"}
            """
        let decoded = try JSONDecoder().decode(NodeSettings.self, from: Data(json.utf8))

        XCTAssertEqual(decoded.allStarAccess, .nodeSecret)
        XCTAssertFalse(decoded.usesWebTransceiver)
    }

    /// The same node reached two ways is two channels: they carry different
    /// credentials, so collapsing them would let a browse re-point a working
    /// node-secret channel at the guest account.
    func testTheSameNodeReachedTwoWaysIsTwoChannels() {
        var direct = wtChannel()
        direct.allStarAccess = .nodeSecret

        XCTAssertFalse(wtChannel().isSamePlace(as: direct))
        XCTAssertTrue(wtChannel().isSamePlace(as: wtChannel()))
    }

    /// One account per operator, not per channel, and never in the slot that
    /// holds a node secret.
    func testThePasswordIsFiledUnderTheCallsign() {
        XCTAssertNotEqual(
            NodeSettings.allStarLinkAccount(for: vk1xyz), wtChannel().secretAccount(for: vk1xyz))
        XCTAssertEqual(
            NodeSettings.allStarLinkAccount(for: OperatorIdentity(callsign: "vk1xyz")),
            NodeSettings.allStarLinkAccount(for: vk1xyz),
            "normalised, so a lower-case callsign finds the password it stored")
    }

    // MARK: - The call the node sees

    /// The whole observed mapping, in one assertion. If AllStarLink changes any
    /// of it, this is the test that should fail.
    func testTheGuestCallPresentsTheObservedParameters() throws {
        let call = try XCTUnwrap(
            CompositionRoot.webTransceiverCall(
                settings: wtChannel(),
                identity: vk1xyz,
                credentials: .init(callToken: token)))

        XCTAssertEqual(call.username, "allstar-public", "a shared guest account, not the callsign")
        XCTAssertEqual(call.secret, "allstar", "static, ships in every node's iax.conf")
        XCTAssertEqual(call.dialledExtension, "s", "the start extension; never the node number")
        XCTAssertEqual(call.callingNumber, "55553", "CALLING NUMBER selects the node")
        XCTAssertEqual(call.callingName, token, "CALLING NAME is the identity proof")
        XCTAssertEqual(call.callsign, "VK1XYZ")
    }

    /// The mistake this rules out is the expensive one: `callsign` is upper-cased
    /// on the way out, so a token routed through it would reach the node
    /// corrupted and the call would be refused for no visible reason.
    func testTheTokenIsNotUpperCasedOnTheWayOut() throws {
        let call = try XCTUnwrap(
            CompositionRoot.webTransceiverCall(
                settings: wtChannel(),
                identity: OperatorIdentity(callsign: "vk1xyz"),
                credentials: .init(callToken: token)))

        XCTAssertEqual(call.callingName, token)
        XCTAssertNotEqual(call.callingName, token.uppercased())
    }

    /// The node secret never reaches a WT call, and the token never reaches a
    /// node-secret one.
    func testTheTwoRoutesDoNotBorrowEachOthersCredentials() throws {
        let call = try XCTUnwrap(
            CompositionRoot.webTransceiverCall(
                settings: wtChannel(),
                identity: vk1xyz,
                credentials: .init(secret: "hunter2", callToken: token)))
        XCTAssertNotEqual(call.secret, "hunter2")

        var direct = wtChannel()
        direct.allStarAccess = .nodeSecret
        XCTAssertNil(
            CompositionRoot.webTransceiverCall(
                settings: direct, identity: vk1xyz,
                credentials: .init(secret: "hunter2", callToken: token)),
            "a node-secret channel is built the way it always was")
    }

    // MARK: - The session

    private func signedIn(
        _ channel: NodeSettings, login: StubPortalLogin, secrets: [String: String] = [:]
    ) -> SessionHarness {
        SessionHarness(
            settings: channel,
            secrets: secrets.merging(
                [NodeSettings.allStarLinkAccount(for: vk1xyz): "portal-password"]
            ) { $1 },
            portalLogin: login)
    }

    /// AllStarLink's tokens admit one call, so a second connection with the
    /// first one's token would be refused.
    func testEveryConnectionAsksForItsOwnToken() async {
        let login = StubPortalLogin()
        let harness = signedIn(wtChannel(), login: login)

        await harness.session.connect()
        XCTAssertEqual(harness.session.connection, .connected)
        await harness.session.disconnect()
        await harness.session.connect()

        XCTAssertEqual(
            harness.credentialsSeen.map(\.callToken), ["token1/VK1XYZ", "token2/VK1XYZ"])
        XCTAssertEqual(login.calls.map(\.password), ["portal-password", "portal-password"])
        XCTAssertFalse(
            harness.secretStore.all.values.contains { $0.contains("token") },
            "a used token is worth nothing, so none is stored")
    }

    /// The password goes to allstarlink.org only when the channel needs it.
    func testANodeSecretChannelDoesNotSignIn() async {
        var direct = wtChannel()
        direct.allStarAccess = .nodeSecret
        let login = StubPortalLogin()
        let harness = signedIn(direct, login: login)

        await harness.session.connect()

        XCTAssertEqual(harness.session.connection, .connected)
        XCTAssertTrue(login.calls.isEmpty)
        XCTAssertEqual(harness.credentialsSeen.last?.callToken, "")
    }

    func testConnectingWithoutSigningInSaysSo() async {
        let login = StubPortalLogin()
        let harness = SessionHarness(settings: wtChannel(), portalLogin: login)

        await harness.session.connect()

        XCTAssertEqual(harness.session.connection, .disconnected)
        XCTAssertEqual(harness.session.alert?.title, "Sign in to AllStarLink")
        XCTAssertTrue(login.calls.isEmpty)
        XCTAssertEqual(harness.linksMade, 0)
    }

    /// A refusal might be an inactive account, so the password is kept: only the
    /// operator signs out.
    func testARefusedSignInPlacesNoCallAndKeepsThePassword() async {
        let harness = signedIn(wtChannel(), login: StubPortalLogin(failure: .refused))

        await harness.session.connect()

        XCTAssertEqual(harness.session.connection, .disconnected)
        XCTAssertEqual(harness.session.alert?.title, "Could not sign in to AllStarLink")
        XCTAssertEqual(harness.linksMade, 0)
        XCTAssertEqual(harness.session.allStarLinkPassword, "portal-password")
    }

    /// Hanging up while the token is being fetched must not be followed by a
    /// call when it arrives.
    func testCancellingDuringTheSignInPlacesNoCall() async {
        let login = StubPortalLogin(gated: true)
        let harness = signedIn(wtChannel(), login: login)

        let connecting = Task { await harness.session.connect() }
        await waitUntil("the sign-in to start") { login.calls.count == 1 }
        await harness.session.disconnect()
        login.release()
        await connecting.value

        XCTAssertEqual(harness.session.connection, .disconnected)
        XCTAssertEqual(harness.linksMade, 0)
        XCTAssertNil(harness.session.alert)
    }

    /// The trap this avoids: writing an empty secret while connecting with the
    /// account would delete the password of a node-secret channel to the same
    /// node.
    func testConnectingWithTheAccountDoesNotEraseAStoredNodeSecret() async {
        var direct = wtChannel()
        direct.allStarAccess = .nodeSecret
        direct.username = "vk1xyz"
        var guest = direct
        guest.allStarAccess = .webTransceiver
        let harness = signedIn(
            guest, login: StubPortalLogin(),
            secrets: [direct.secretAccount(for: vk1xyz): "hunter2"])

        await harness.session.connect()

        XCTAssertEqual(harness.session.connection, .connected)
        XCTAssertEqual(
            harness.secretStore.all[direct.secretAccount(for: vk1xyz)], "hunter2",
            "the node secret is untouched")
    }

    /// The account follows the operator, not the channel, so a channel change
    /// keeps it and a change of callsign does not.
    func testThePasswordFollowsTheCallsignAndNotTheChannel() {
        let guest = wtChannel()
        let other = SessionHarness.otherSettings
        let harness = SessionHarness(
            settings: nil, channels: [guest, other], selectedID: guest.id,
            secrets: [NodeSettings.allStarLinkAccount(for: vk1xyz): "portal-password"])

        harness.session.select(other.id)
        XCTAssertEqual(harness.session.allStarLinkPassword, "portal-password")

        harness.session.identity.callsign = "VK1ABC"
        XCTAssertEqual(harness.session.allStarLinkPassword, "", "another account's password")

        harness.session.identity.callsign = "vk1xyz"
        XCTAssertEqual(harness.session.allStarLinkPassword, "portal-password")
    }
}
