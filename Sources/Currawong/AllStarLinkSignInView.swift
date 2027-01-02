// SPDX-License-Identifier: Apache-2.0

import SwiftUI

/// Signing in to allstarlink.org, or out again. Shown in Settings and in the
/// details of a channel that uses the account; there is one account, so a change
/// in either place is a change in both.
struct AllStarLinkSignInView: View {
    @ObservedObject var session: RadioSession
    @ObservedObject var portalLogin: PortalLoginController

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !session.allStarLinkPassword.isEmpty {
                signedIn
            } else if portalLogin.isAvailable {
                signInControls
            } else {
                // Only in previews or builds without a login.
                Label("Signing in is not available.", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var signedIn: some View {
        HStack(spacing: 10) {
            Label(
                "Signed in as \(session.identity.normalisedCallsign)",
                systemImage: "checkmark.circle")
                .font(.callout)

            Button("Sign out") { session.setAllStarLinkPassword("") }
                .buttonStyle(.borderless)
                .font(.caption)
        }
    }

    @ViewBuilder
    private var signInControls: some View {
        LabelledField(label: "allstarlink.org password", systemImage: "lock") {
            SecureField("", text: $portalLogin.password)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("allStarLink.password")
                .onChange(of: portalLogin.password) { newValue in
                    // A refusal empties the field, and must stay on screen.
                    if !newValue.isEmpty { portalLogin.clearFailure() }
                }
                .onSubmit(signIn)
        }

        HStack(spacing: 10) {
            Button(portalLogin.isWorking ? "Signing in…" : "Sign in", action: signIn)
                .buttonStyle(.borderedProminent)
                .disabled(portalLogin.isWorking)

            if portalLogin.isWorking {
                ProgressView().controlSize(.small)
                Button("Stop") { portalLogin.cancel() }
                    .buttonStyle(.borderless)
                    .font(.caption)
            }
        }

        Text(
            "Your password is kept in the Keychain and sent only to AllStarLink, each time "
            + "you connect this way.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

        if let failure = portalLogin.failure {
            Label(failure, systemImage: "exclamationmark.triangle")
                .font(.caption)
                .foregroundStyle(.orange)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func signIn() {
        portalLogin.logIn(callsign: session.identity.callsign) { password in
            session.setAllStarLinkPassword(password)
        }
    }
}
