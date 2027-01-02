// SPDX-License-Identifier: Apache-2.0

import Foundation

// MARK: - The seam

/// Exchanges an allstarlink.org login for what one call presents, in the app's
/// own vocabulary.
///
/// Mirrors the library's `AppAuthTokenSource`, which only
/// `CompositionRoot.swift` may name, and keeps the tests off the network.
protocol PortalLogin: Sendable {
    /// - Parameters:
    ///   - callsign: the account's callsign.
    ///   - password: the **allstarlink.org** password, not a node secret.
    /// - Returns: what the call presents, ready to send unaltered. It admits
    ///   one call, so it is never stored.
    /// - Throws: ``PortalLoginFailure``.
    func callToken(callsign: String, password: String) async throws -> String
}

/// Why signing in failed, in terms the operator can act on. Library cases that
/// mean the same to them are merged; the mapping is
/// `PortalLoginFailure.init(_:)` in `CompositionRoot`.
enum PortalLoginFailure: Error, Equatable, CustomStringConvertible {
    /// Not accepted. AllStarLink gives no reason, so a wrong password and an
    /// account that is not active are the same answer.
    case refused

    /// The callsign cannot be an account name, which has no suffix.
    case unusableCallsign

    /// Too many attempts. Trying again at once makes the wait longer.
    case tooManyAttempts

    /// The endpoint no longer understands the request.
    case endpointChanged

    /// Unreachable, or answered with something other than its JSON.
    case unreachable(String)

    /// Whether the operator should be asked for their password again.
    var wantsPasswordAgain: Bool { self == .refused }

    var description: String {
        switch self {
        case .refused:
            return
                "allstarlink.org did not accept that callsign and password. Use your "
                + "allstarlink.org login, not a node secret, and check that your account there "
                + "is active."
        case .unusableCallsign:
            return
                "Your AllStarLink account is under your callsign alone. Remove anything after "
                + "it, such as /P, in Settings."
        case .tooManyAttempts:
            return "allstarlink.org has had too many sign-ins from you. Wait ten minutes, then "
                + "try again."
        case .endpointChanged:
            return
                "allstarlink.org has changed how signing in works, and the app needs an update."
        case .unreachable(let detail):
            return "Could not reach allstarlink.org: \(detail)"
        }
    }
}

/// The random ID AllStarLink asks each installation of an app to send, which it
/// uses to limit how often tokens are requested. Made once and kept. It says
/// nothing about the operator.
enum AllStarLinkClientID {
    static let key = "au.charlesmartin.currawong.allStarLinkClientID"

    static func load(from defaults: UserDefaults = DefaultsSuite.resolved) -> UUID {
        if let saved = defaults.string(forKey: key).flatMap(UUID.init(uuidString:)) {
            return saved
        }
        let made = UUID()
        defaults.set(made.uuidString, forKey: key)
        return made
    }
}

// MARK: - The controller

/// The state of signing in to allstarlink.org. A controller, not view state, so
/// the round trip survives the pane going away.
///
/// Signing in asks for a token and discards it: that it was granted is the proof
/// that the password is right. The typed password is cleared once accepted or
/// refused; other failures keep it for a retry.
@MainActor
final class PortalLoginController: ObservableObject {
    /// Typed into the password field.
    @Published var password = ""

    /// Whether a login is in flight.
    @Published private(set) var isWorking = false

    /// The last failure, ready to show. Cleared when another attempt starts.
    @Published private(set) var failure: String?

    /// `false` when no ``PortalLogin`` was supplied.
    var isAvailable: Bool { login != nil }

    private let login: (any PortalLogin)?
    private var task: Task<Void, Never>?

    init(login: (any PortalLogin)? = nil) {
        self.login = login
    }

    /// Signs in, and hands the accepted password to `save`.
    ///
    /// - Parameters:
    ///   - callsign: the operator's. An empty one is refused, not sent.
    ///   - save: receives the password on success. The controller does not store
    ///     it: the Keychain slot has one owner, ``RadioSession``.
    func logIn(callsign: String, save: @escaping @MainActor (String) -> Void) {
        guard let login, !isWorking else { return }

        let callsign = callsign.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !callsign.isEmpty else {
            failure = "Enter your callsign first. The login is your callsign and password."
            return
        }
        guard !password.isEmpty else {
            failure = "Enter your allstarlink.org password."
            return
        }

        failure = nil
        isWorking = true
        let password = self.password

        task = Task { [weak self] in
            do {
                _ = try await login.callToken(callsign: callsign, password: password)
                guard !Task.isCancelled else { return }
                self?.finish()
                save(password)
            } catch {
                guard !Task.isCancelled else { return }
                self?.fail(with: error as? PortalLoginFailure ?? .unreachable("\(error)"))
            }
        }
    }

    /// Abandons a login in flight, keeping the typed password for a retry.
    func cancel() {
        task?.cancel()
        task = nil
        isWorking = false
    }

    /// Clears the last failure.
    func clearFailure() {
        failure = nil
    }

    private func finish() {
        isWorking = false
        task = nil
        password = ""
    }

    private func fail(with error: PortalLoginFailure) {
        isWorking = false
        task = nil
        failure = error.description
        if error.wantsPasswordAgain { password = "" }
    }
}
