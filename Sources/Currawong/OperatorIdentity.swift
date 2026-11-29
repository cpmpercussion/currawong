// SPDX-License-Identifier: Apache-2.0

import Foundation

/// Who is operating, app-wide: the licence belongs to the person, not the
/// channel.
///
/// A struct rather than loose strings, so a callsign and a password can never
/// be swapped in a call — which would transmit the password as a callsign.
struct OperatorIdentity: Equatable, Sendable, Codable {
    /// The operator's callsign, sent as the calling name in every mode. Stored
    /// as typed; uppercased by ``validated()``.
    var callsign: String

    /// **EchoLink.** The operator's name, shown to the far end and in the
    /// directory. May be empty.
    var operatorName: String

    /// **EchoLink.** A short location for the directory listing. May be empty.
    var location: String

    init(callsign: String = "", operatorName: String = "", location: String = "") {
        self.callsign = callsign
        self.operatorName = operatorName
        self.location = location
    }

    /// Nobody identified yet.
    static let empty = OperatorIdentity()

    /// What is wrong with an identity the operator has typed.
    enum ValidationError: Error, Equatable, CustomStringConvertible {
        case missingCallsign
        /// The callsign is not one an M17 reflector will link. Raised only for
        /// an M17 channel: see ``reflectorAccepts(_:)``.
        case notAnM17Callsign(String)

        var description: String {
            switch self {
            case .missingCallsign:
                return "Enter your callsign. Transmitting without identifying is not legal anywhere."
            case .notAnM17Callsign(let callsign):
                return "M17 reflectors only link a callsign shaped like one: one or two letters, "
                    + "one or two digits, then up to four letters, as in VK1XYZ. A suffix such "
                    + "as VK1XYZ-P is fine. \"\(callsign)\" is not, and a reflector ignores it "
                    + "without saying why. Change it in Settings."
                    + (OperatorIdentity.suggestion(for: callsign).map { " " + Self.didYouMean($0) } ?? "")
            }
        }

        /// "Did you mean …?" for a callsign ``suggestion(for:)`` produced.
        static func didYouMean(_ suggestion: String) -> String {
            "Did you mean \(suggestion), with digits where it has the letters O or I?"
        }
    }

    /// The callsign the operator probably meant, when swapping one letter O
    /// for a zero, or one letter I for a one, makes a refused callsign one an
    /// M17 reflector accepts. Nil when it is already accepted, or when no
    /// single swap, or more than one, would fix it: a guess between two is
    /// worse than none.
    static func suggestion(for callsign: String) -> String? {
        guard !reflectorAccepts(callsign) else { return nil }
        let characters = Array(callsign)
        var fixes = Set<String>()
        for (index, character) in characters.enumerated() {
            let digit: Character
            switch character {
            case "O": digit = "0"
            case "I": digit = "1"
            default: continue
            }
            var candidate = characters
            candidate[index] = digit
            let fixed = String(candidate)
            if reflectorAccepts(fixed) { fixes.insert(fixed) }
        }
        return fixes.count == 1 ? fixes.first : nil
    }

    /// Whether an M17 reflector will link this callsign.
    ///
    /// The pattern is mrefd's, the reflector most of the M17 network runs:
    /// its CONN handler matches the callsign against it and, on a miss, logs
    /// the packet and **sends nothing back**. The client cannot tell that from
    /// a reflector that is offline: both are an ACKN timeout. See BU-28.
    ///
    /// Written in ICU syntax from mrefd's POSIX one, which is why the separator
    /// class spells out the backslash and the dot: in POSIX brackets a
    /// backslash is literal. `[ -/]` is a range, space to slash, in both.
    ///
    /// Only M17 is held to it. Nothing says an AllStarLink or EchoLink node
    /// wants the same shape, and special-event calls with three or more digits
    /// (VK100WIA) are legitimate there.
    static func reflectorAccepts(_ callsign: String) -> Bool {
        let range = NSRange(callsign.startIndex..., in: callsign)
        return m17CallsignPattern.firstMatch(in: callsign, range: range) != nil
    }

    private static let m17CallsignPattern = try! NSRegularExpression(
        pattern: #"^([0-9]?[A-Z]{1,2}[0-9]{0,2}/)?[0-9]?[A-Z]{1,2}[0-9]{1,2}[A-Z]{1,4}([ -/.\\][A-Z0-9 -/.\\]*)?$"#)

    /// Whether the callsign as typed looks like one, for a hint under the
    /// field. Judged after the same trimming and uppercasing as
    /// ``validated()``, so it never complains about case. Empty is not
    /// flagged here: the field's own placeholder covers that.
    var callsignLooksValid: Bool {
        let callsign = normalisedCallsign
        return callsign.isEmpty || Self.reflectorAccepts(callsign)
    }

    /// The callsign in the one form anything durable may be keyed by. Use this,
    /// not ``callsign``, for any Keychain account name, or a secret filed under
    /// one spelling is lost under another.
    var normalisedCallsign: String {
        callsign.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }

    /// The identity trimmed, with the callsign uppercased and required. Name
    /// and location are optional display text and keep their case.
    func validated() throws -> OperatorIdentity {
        let trimmed = callsign.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !trimmed.isEmpty else { throw ValidationError.missingCallsign }
        return OperatorIdentity(
            callsign: trimmed,
            operatorName: operatorName.trimmingCharacters(in: .whitespacesAndNewlines),
            location: location.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
