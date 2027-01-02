// SPDX-License-Identifier: Apache-2.0

import XCTest

@testable import Currawong

/// APP-12 and APP-53: the settings screen's two stored accounts, and signing in
/// to AllStarLink. Nothing here touches the network: ``PortalLogin`` is stubbed.
@MainActor
final class SettingsAccountsTests: XCTestCase {
    private let vk1xyz = OperatorIdentity(callsign: "VK1XYZ")

    // MARK: - Helpers

    /// Waits until the login has actually reached the stub.
    ///
    /// The counterpart to ``settleLogin(_:)``, for the gated stub that never
    /// returns: what needs waiting for there is the *entry*, not the result.
    private func settleFirstCall(to login: StubPortalLogin) async {
        for _ in 0 ..< 100 where login.calls.isEmpty {
            await Task.yield()
        }
    }

    private func settleLogin(_ controller: PortalLoginController) async {
        // The controller runs its fetch in a `Task`; yielding lets it finish. The
        // bound is generous rather than tight — a machine under load needs more
        // yields, and the cost of a spare iteration is nothing while the cost of
        // too few is a test that fails for no reason.
        for _ in 0 ..< 100 where controller.isWorking {
            await Task.yield()
        }
    }

    // MARK: - Signing in to AllStarLink

    func testSigningInIsUnavailableWithoutALogin() {
        let controller = PortalLoginController()

        XCTAssertFalse(controller.isAvailable)
        controller.password = "hunter2"
        controller.logIn(callsign: "VK1XYZ") { _ in XCTFail("nothing to sign in with") }
        XCTAssertFalse(controller.isWorking)
    }

    /// The whole path, as the screen drives it: the controller checks the
    /// password, and the session stores it.
    func testSigningInEndsWithThePasswordInTheKeychain() async {
        let login = StubPortalLogin()
        let harness = SessionHarness(
            secrets: [NodeSettings.retiredWebTransceiverAccount(for: vk1xyz): "1b59df18107e"])
        let controller = PortalLoginController(login: login)
        controller.password = "portal-password "

        controller.logIn(callsign: harness.session.identity.callsign) {
            harness.session.setAllStarLinkPassword($0)
        }
        await settleLogin(controller)

        XCTAssertEqual(login.calls.map(\.callsign), ["VK1XYZ"])
        XCTAssertEqual(login.calls.map(\.password), ["portal-password "])
        XCTAssertEqual(controller.password, "", "the field does not keep it")
        XCTAssertNil(controller.failure)
        XCTAssertEqual(
            harness.secretStore.all,
            [NodeSettings.allStarLinkAccount(for: vk1xyz): "portal-password "],
            "stored as accepted, and the old reusable token is gone")
        XCTAssertEqual(harness.linksMade, 0, "nothing was connected")
    }

    /// The one failure where re-typing may be the answer, so it is the one that
    /// clears the field.
    func testARefusalIsReportedAndTheFieldIsCleared() async {
        let controller = PortalLoginController(login: StubPortalLogin(failure: .refused))
        controller.password = "wrong"

        controller.logIn(callsign: "VK1XYZ") { _ in XCTFail("a refused password was saved") }
        await settleLogin(controller)

        XCTAssertEqual(controller.password, "")
        XCTAssertEqual(controller.failure, PortalLoginFailure.refused.description)
    }

    /// Nothing the operator retypes would help, and clearing the field would
    /// suggest otherwise.
    func testOtherFailuresKeepTheTypedPassword() async {
        let controller = PortalLoginController(
            login: StubPortalLogin(failure: .unreachable("timed out")))
        controller.password = "portal-password"

        controller.logIn(callsign: "VK1XYZ") { _ in XCTFail("an unchecked password was saved") }
        await settleLogin(controller)

        XCTAssertEqual(controller.password, "portal-password")
        XCTAssertNotNil(controller.failure)
    }

    func testAnEmptyCallsignOrPasswordIsRefusedBeforeAnythingIsSent() {
        let login = StubPortalLogin()
        let controller = PortalLoginController(login: login)

        controller.password = "portal-password"
        controller.logIn(callsign: "   ") { _ in XCTFail("nothing should be sent") }
        XCTAssertNotNil(controller.failure)

        controller.password = ""
        controller.logIn(callsign: "VK1XYZ") { _ in XCTFail("nothing should be sent") }
        XCTAssertNotNil(controller.failure)
        XCTAssertTrue(login.calls.isEmpty)
    }

    func testASecondAttemptIsIgnoredWhileOneIsInFlightAndCancelStopsIt() async {
        let login = StubPortalLogin(gated: true)
        let controller = PortalLoginController(login: login)
        controller.password = "portal-password"

        controller.logIn(callsign: "VK1XYZ") { _ in XCTFail("it was cancelled") }
        XCTAssertTrue(controller.isWorking, "set synchronously, before the task runs")
        await settleFirstCall(to: login)
        XCTAssertEqual(login.calls.count, 1)

        controller.logIn(callsign: "VK1XYZ") { _ in }
        XCTAssertEqual(login.calls.count, 1, "one login at a time")

        controller.cancel()
        XCTAssertFalse(controller.isWorking)
        XCTAssertEqual(
            controller.password, "portal-password",
            "a cancelled attempt is usually one about to be retried")
        login.release()
    }

    func testSigningOutClearsTheSlot() {
        let harness = SessionHarness(
            secrets: [NodeSettings.allStarLinkAccount(for: vk1xyz): "portal-password"])
        XCTAssertEqual(harness.session.allStarLinkPassword, "portal-password")

        XCTAssertTrue(harness.session.setAllStarLinkPassword(""))

        XCTAssertEqual(harness.session.allStarLinkPassword, "")
        XCTAssertTrue(harness.secretStore.all.isEmpty)
    }

    func testAFailedPasswordWriteIsReportedButItStillWorksThisRun() {
        let harness = SessionHarness()
        harness.secretStore.failWrites = true

        XCTAssertFalse(harness.session.setAllStarLinkPassword("portal-password"))

        XCTAssertEqual(harness.session.allStarLinkPassword, "portal-password")
        XCTAssertEqual(harness.session.alert?.title, "Could not save the password")
    }

    /// One for each installation, not one for each launch.
    func testTheClientIDIsMadeOnceAndKept() throws {
        let suite = "au.charlesmartin.currawong.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let first = AllStarLinkClientID.load(from: defaults)
        XCTAssertEqual(AllStarLinkClientID.load(from: defaults), first)
    }

    // MARK: - The EchoLink account

    /// One password per callsign, which is how the Keychain has always held it —
    /// the settings screen is only the first place to say so.
    func testTheEchoLinkAccountIsFiledUnderTheCallsignAndLoadedAtLaunch() {
        let harness = SessionHarness(
            secrets: [NodeSettings.echoLinkAccount(for: vk1xyz): "account-password"])

        XCTAssertEqual(harness.session.echoLinkAccountPassword, "account-password")
        XCTAssertEqual(
            NodeSettings.echoLinkAccount(for: OperatorIdentity(callsign: "vk1xyz")),
            NodeSettings.echoLinkAccount(for: vk1xyz),
            "normalised, so a lower-case callsign finds what it stored")
    }

    func testSavingTheEchoLinkPasswordReachesTheKeychain() {
        let harness = SessionHarness()

        XCTAssertTrue(harness.session.setEchoLinkAccountPassword("account-password"))

        XCTAssertEqual(
            harness.secretStore.all[NodeSettings.echoLinkAccount(for: vk1xyz)],
            "account-password")
    }

    /// **APP-14.** Changing the password changes what a connection sends, with
    /// no mirror into `secret` to keep in step.
    ///
    /// This used to assert the mirror — `if settings.mode == .echoLink { secret =
    /// password }` — which made *which* password a connection used depend on
    /// which channel was selected when it was typed. The property that matters is
    /// the one below: what the link is built with.
    func testChangingItChangesWhatAConnectionSends() async {
        let echo = SessionHarness.echoLinkSettings
        let harness = SessionHarness(
            settings: echo,
            secrets: [echo.secretAccount(for: vk1xyz): "old-password"])
        XCTAssertEqual(harness.session.echoLinkAccountPassword, "old-password", "precondition")
        XCTAssertEqual(harness.session.secret, "", "and not in the channel's own field")

        harness.session.setEchoLinkAccountPassword("new-password")
        XCTAssertEqual(harness.session.echoLinkAccountPassword, "new-password")

        await harness.session.connect()

        XCTAssertEqual(harness.credentialsSeen.last?.secret, "new-password")
    }

    /// A password pasted with a trailing newline used to pass every emptiness
    /// check and every "Stored in the Keychain" indicator, and then fail the
    /// digest at the directory server — which reads as a password that is right
    /// and rejected.
    func testTheEchoLinkPasswordIsTrimmed() {
        let harness = SessionHarness()

        harness.session.setEchoLinkAccountPassword("  account-password\n")

        XCTAssertEqual(harness.session.echoLinkAccountPassword, "account-password")
        XCTAssertEqual(
            harness.secretStore.all[NodeSettings.echoLinkAccount(for: vk1xyz)],
            "account-password")
    }

    /// And it must *not* reach into a channel of another mode, whose `secret` is
    /// a node secret that has nothing to do with EchoLink.
    func testChangingItLeavesAnAllStarChannelsSecretAlone() {
        let allStar = SessionHarness.goodSettings
        let harness = SessionHarness(
            settings: allStar,
            secrets: [allStar.secretAccount(for: vk1xyz): "hunter2"])

        harness.session.setEchoLinkAccountPassword("account-password")

        XCTAssertEqual(harness.session.secret, "hunter2")
        XCTAssertEqual(
            harness.secretStore.all[allStar.secretAccount(for: vk1xyz)], "hunter2",
            "and nothing was written over the node secret")
    }

    func testAFailedEchoLinkWriteIsReportedButWorksThisRun() {
        let harness = SessionHarness()
        harness.secretStore.failWrites = true

        XCTAssertFalse(harness.session.setEchoLinkAccountPassword("account-password"))

        XCTAssertEqual(harness.session.echoLinkAccountPassword, "account-password")
        XCTAssertEqual(harness.session.alert?.title, "Could not save the password")
    }

    /// The two credentials the settings screen holds must not be filed together:
    /// they are passwords to different services.
    func testTheTwoAccountsAreSeparateSlots() {
        XCTAssertNotEqual(
            NodeSettings.allStarLinkAccount(for: vk1xyz),
            NodeSettings.echoLinkAccount(for: vk1xyz))
    }
}
