// SPDX-License-Identifier: Apache-2.0

import XCTest

@testable import Currawong

/// The operator's callsign, which is app-wide rather than per channel.
final class OperatorIdentityTests: XCTestCase {
    func testACallsignIsTrimmedAndUppercased() throws {
        let validated = try OperatorIdentity(callsign: " vk1xyz\n").validated()
        XCTAssertEqual(validated.callsign, "VK1XYZ")
    }

    /// The one rule this type exists to enforce.
    func testAnEmptyCallsignIsRefused() {
        for empty in ["", "   ", "\n\t"] {
            XCTAssertThrowsError(try OperatorIdentity(callsign: empty).validated()) {
                XCTAssertEqual(
                    $0 as? OperatorIdentity.ValidationError, .missingCallsign,
                    "\(empty.debugDescription) is not a callsign")
            }
        }
    }

    /// mrefd's pattern, checked against what M17-CBR actually did with each
    /// callsign on 2026-11-29 (BU-28), plus the shapes the pattern allows.
    func testTheM17PatternMatchesWhatTheReflectorAccepted() {
        for accepted in [
            "Q0TEST", "N0CALL", "N0CALL-R", "VK1CPM-T", "VK1XYZ", "AP1TEST", "X0TEST",
            "W1AW", "2E0ABC", "VK2/G4ABC", "VK1XYZ/P", "VK1XYZ M", "VK1XYZ.1",
        ] {
            XCTAssertTrue(OperatorIdentity.reflectorAccepts(accepted), accepted)
        }
        for refused in [
            "QWW", "APPTEST", "NOCALL", "TEST1", "APPTEST1", "APP1TEST",
            "VK100WIA", "vk1xyz", "", "VK1", "VK1ABCDE",
        ] {
            XCTAssertFalse(OperatorIdentity.reflectorAccepts(refused), refused)
        }
    }

    /// The hint judges the normalised form, so lowercase is not a complaint,
    /// and stays quiet on an empty field.
    func testTheHintIgnoresCaseAndEmptiness() {
        XCTAssertTrue(OperatorIdentity(callsign: " vk1xyz ").callsignLooksValid)
        XCTAssertTrue(OperatorIdentity(callsign: "").callsignLooksValid)
        XCTAssertFalse(OperatorIdentity(callsign: "qww").callsignLooksValid)
    }

    /// A letter O or I where the digit belongs is the likeliest typo of a
    /// callsign read off a page, Q0TEST in the review notes among them.
    func testALetterWhereADigitBelongsGetsASuggestion() {
        XCTAssertEqual(OperatorIdentity.suggestion(for: "QOTEST"), "Q0TEST")
        XCTAssertEqual(OperatorIdentity.suggestion(for: "VKIXYZ"), "VK1XYZ")
        XCTAssertEqual(OperatorIdentity.suggestion(for: "NOCALL"), "N0CALL")
    }

    func testNoSuggestionWhenNoneOrSeveralWouldDo() {
        XCTAssertNil(OperatorIdentity.suggestion(for: "Q0TEST"), "already accepted")
        XCTAssertNil(OperatorIdentity.suggestion(for: "QWW"), "no O or I to swap")
        XCTAssertNil(OperatorIdentity.suggestion(for: "APPTEST"), "no O or I to swap")
        XCTAssertNil(OperatorIdentity.suggestion(for: "KOOA"), "K0OA and KO0A both pass")
    }

    func testTheConnectComplaintOffersTheSuggestion() {
        let message = OperatorIdentity.ValidationError.notAnM17Callsign("QOTEST").description
        XCTAssertTrue(message.contains("Did you mean Q0TEST"))
        XCTAssertFalse(
            OperatorIdentity.ValidationError.notAnM17Callsign("QWW").description
                .contains("Did you mean"))
    }

    func testTheComplaintHasWordsForTheOperator() {
        XCTAssertFalse(OperatorIdentity.ValidationError.missingCallsign.description.isEmpty)
    }

    /// The Keychain account strings are unchanged by the hoist, which is what
    /// keeps every secret already stored findable. The callsign now arrives as
    /// a parameter instead of a field, and that must be the only difference.
    func testTheKeychainAccountsStillReadTheSameWay() {
        let identity = OperatorIdentity(callsign: "VK1XYZ")

        let allStar = NodeSettings(
            host: "node.example.org", port: 4569, node: "55553", username: "vk1xyz")
        XCTAssertEqual(
            allStar.secretAccount(for: identity), "vk1xyz@node.example.org:4569/55553",
            "the AllStarLink form is frozen and does not use the callsign at all")

        let m17 = NodeSettings(
            mode: .m17, host: "ref.example.org", port: 17000, module: "A")
        XCTAssertEqual(m17.secretAccount(for: identity), "m17:VK1XYZ@ref.example.org:17000/A")

        let echoLink = NodeSettings(mode: .echoLink, host: "proxy.example.org", port: 8100)
        XCTAssertEqual(echoLink.secretAccount(for: identity), "echolink:VK1XYZ")
    }

    /// Changing the callsign changes which secret is looked up in two of the
    /// three modes, and must not in the third. Worth pinning: this is what
    /// happens to a stored password when an operator switches to a contest
    /// call, and the answer is "the other account's password is still there".
    func testChangingTheCallsignRepointsOnlyTheModesKeyedByIt() {
        let mine = OperatorIdentity(callsign: "VK1XYZ")
        let contest = OperatorIdentity(callsign: "VK1ABC")

        let allStar = NodeSettings(host: "node.example.org", node: "55553", username: "vk1xyz")
        XCTAssertEqual(allStar.secretAccount(for: mine), allStar.secretAccount(for: contest))

        let echoLink = NodeSettings(mode: .echoLink, host: "proxy.example.org")
        XCTAssertNotEqual(echoLink.secretAccount(for: mine), echoLink.secretAccount(for: contest))
    }

    // MARK: - Name and location

    /// Trimmed, but neither required nor uppercased: they are display text
    /// shown to another human, and blank is a legitimate thing to say.
    func testTheNameAndLocationAreTrimmedButOptional() throws {
        let validated = try OperatorIdentity(
            callsign: "vk1xyz", operatorName: "  Charles ", location: " Canberra\n"
        ).validated()

        XCTAssertEqual(validated.operatorName, "Charles")
        XCTAssertEqual(validated.location, "Canberra")

        let bare = try OperatorIdentity(callsign: "VK1XYZ").validated()
        XCTAssertEqual(bare.operatorName, "")
        XCTAssertEqual(bare.location, "")
    }

    func testAMissingNameAndLocationDoNotBlockValidation() throws {
        XCTAssertNoThrow(
            try OperatorIdentity(callsign: "VK1XYZ", operatorName: "", location: "").validated())
    }

    /// Neither touches the Keychain account. Only the callsign keys a secret,
    /// so an operator who moves house must not be asked for their EchoLink
    /// password again.
    func testChangingTheNameOrLocationDoesNotRepointASecret() {
        let home = OperatorIdentity(
            callsign: "VK1XYZ", operatorName: "Charles", location: "Canberra")
        var away = home
        away.location = "Sydney"
        away.operatorName = "Chas"

        let echoLink = NodeSettings(mode: .echoLink, host: "proxy.example.org")
        XCTAssertEqual(echoLink.secretAccount(for: home), echoLink.secretAccount(for: away))
    }

    func testItRoundTripsThroughCodable() throws {
        let identity = OperatorIdentity(
            callsign: "VK1XYZ", operatorName: "Charles", location: "Canberra")
        let data = try JSONEncoder().encode(identity)
        XCTAssertEqual(try JSONDecoder().decode(OperatorIdentity.self, from: data), identity)
    }
}
