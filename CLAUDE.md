# Currawong — agent instructions

The SwiftUI client for the `swift-hamvoip` protocol libraries. Apache-2.0.

**Start here: `docs/DEVELOPMENT-PLAN.md`** — this app's task list (`APP-*`,
`BLE-*`), moved out of the library repo on 2026-08-21, and `docs/BRINGUP.md`,
its fault list (`BU-*`). Features in the first, things that should already work
in the second.

**Two things still live in the library repo and are still authoritative:**
`../swift-hamvoip/docs/DEVELOPMENT-PLAN.md` §1 "How to work", which governs this
repo as much as that one, and
`../swift-hamvoip/docs/DESIGN-REQUIREMENTS.md`, the only source of requirement
IDs (`FR-*`, `SF-*`, `PD-*`, `PT-*`, `OQ-*`, `NG-*`). Do not restate a
requirement here; cite it.
**A change to the library is a separate task and pull request in that repo**,
under its own `CLAUDE.md`, and reaches the app only as a release. Never mix the
two in one change. See "Library changes" below.

## Decisions already made — do not revisit

- App name **Currawong**; bundle identifier **`au.charlesmartin.currawong`**.
  Extensions extend it (`au.charlesmartin.currawong.liveactivity`); the Keychain
  access group is `$(TeamID).au.charlesmartin.currawong`.
- Separate repo from the library, depending on it via SPM. **Versioned git
  dependency** (`from: 0.1.0`) as of the library's first release — the build no
  longer needs a sibling checkout, and the path dependency must not be
  committed back. A sibling checkout is still how you *read* the plan and the
  requirements, below.
- **xcodegen** with `project.yml`. **The `.xcodeproj` is generated and never
  committed** — change `project.yml`, then `make generate`. So is
  `Sources/Currawong/Info.plist`; edit the `info.properties` block in
  `project.yml` instead.
- Deployment targets **iOS 16.2** / macOS 13. The iOS floor was 16.0, matching
  the library; APP-3 raised it for ActivityKit — 16.1 for the framework, 16.2
  for `ActivityContent`, `update(_:)` and `end(_:dismissalPolicy:)`, which are
  the three that stop the Live Activity from lying. **The library's floor stays
  at iOS 16.0** and must not be bumped from here.

## Hard rules (violations get the PR closed)

- Line 1 of every Swift file: `// SPDX-License-Identifier: Apache-2.0`.
- **PD-4: CallKit MUST NOT be used.** Wrong semantics, regionally restricted.
- **PT-6: volume-button interception MUST NOT be used.** Fails App Store review.
- **PT-5: do not rely on `GCKeyboard`** — foreground-only.
- Background modes are **`audio` and `bluetooth-central` only** (PD-2), and
  only `audio` is declared while the app has no Bluetooth LE input (APP-41). Do
  not add `voip`. Do not request `com.apple.developer.networking.multicast` (PD-3).
- **The app talks to the library through `RadioCore.NetworkClient`.** Views and
  view models use `NetworkClient` and `TransmitState` and know nothing about
  IAX2, M17 or EchoLink. The one exception is the composition root
  (`Sources/Currawong/CompositionRoot.swift`), which constructs the concrete
  `IAX2Client` and its `IAX2Destination`. If you find yourself wanting a
  protocol-specific type anywhere else, **stop and report it** — the fix is a
  missing piece of `NetworkClient` in the library, not a cast up here.
- No third-party dependencies unless a plan task names one.
- Everything must build and test from the terminal. Do not add a workflow that
  requires opening Xcode.

## Safety requirements that shape the UI

- **SF-1** transmit watchdog: enforced by the library's client. The app's
  default is 60 s and its ceiling 180 s (`TransmitTimeout`, APP-45).
- **SF-2** BLE link loss during transmit must drop transmit. Nothing to apply
  it to since APP-41 removed the accessory input; it binds again the day one
  returns.
- **SF-3** audio interruption or route change must drop transmit. Whoever wires
  `RadioCore.AudioPipeline` **must** consume its `signals` stream — the pipeline
  deliberately does not act on interruptions itself. Note also that
  `configureSession()` and `startCapture(onFrame:)` both `throw`.
- **SF-4** transmit state must be visible without unlocking the device (APP-3,
  Live Activity).

A stuck open microphone into a repeater is the failure mode all of this exists
to prevent.

## Working here

```sh
make generate && make build && make test
```

Both must be green before you open a PR, if you are on a Mac. One task per branch
(`task/app-2`, or the branch a cloud session was given), one PR per task.

### From a cloud session

A cloud session runs on Linux: no Xcode, no simulator, and no way to compile this
app. CI on GitHub's Macs does that instead.

- **Open the PR as a draft and let CI compile and test it.** Mark it ready when
  every job is green. Say that CI ran the tests; never say that you did.
- **To see a failure**, read the job's log through the GitHub API. To run the
  tests without a PR, start the `CI` workflow on your branch.
- **To read the library**, attach or clone `cpmpercussion/swift-hamvoip` beside
  this repo, so that the `../swift-hamvoip` paths here resolve.
- **Nothing a session can run proves audio, Bluetooth, the lock screen or a real
  node.** Put what needs trying in the PR and in `TestFlight/WhatToTest.en-US.txt`,
  and leave the fault open in `docs/BRINGUP.md` until it has been tried.
- **The maintainer merges.** A merge to `main` goes straight to testers.

### Library changes

1. Make the change in `swift-hamvoip`, in its own PR.
2. Before it is released, run this repo's `CI` workflow with `library_ref` set to
   the library branch. That builds and tests the app against it.
3. The library releases a new version, following "Releasing" in its `CLAUDE.md`.
4. Here, run `scripts/bump-library.py X.Y.Z` and correct the version comment in
   `project.yml`. It updates `ci_scripts/Package.resolved`, which is the version
   CI and Xcode Cloud build. On a Mac, `make resolved` refreshes that file too.

## TestFlight

Every merge to `main` is archived by Xcode Cloud for iOS and macOS. Who receives
the builds is set in App Store Connect and cannot be changed from here (`APP-25`).

`TestFlight/WhatToTest.en-US.txt` is what testers read with each build. **When a
PR changes what a tester should try, or fixes or adds a known fault, update it in
the same PR.** Keep it plain text, under 4000 characters.

- **CI enforces this.** `scripts/check-tester-notes.py` fails a PR that changes
  the app but not the notes. If a tester would notice nothing, put a line
  `Nothing to test: <why>` in a commit message.
- **Ask for everything the PR still needs tried on a device**, not only part of it.
- **Clear old items.** Something new stays in the notes until the maintainer says
  it works or reports a fault in it. Whoever next edits the file then removes it,
  or moves the fault to the known ones. If you can't tell whether it was tried,
  leave it.

## Comments

Comments describe the code as it is now: what it does, and why it has to be
that way when the code cannot say so itself. Aim for a comment a reader needs,
not the account of how the code got here.

- **History goes in the commit message or `docs/BRINGUP.md`**, never in a
  comment. No "this used to…", no failed fixes, no dates, no "found on air".
  `git log -S` finds the story; a comment that retells it goes stale.
- **Cite IDs as pointers.** A requirement ID (`SF-*`, `PD-*`, `FR-*`, `PT-*`)
  belongs wherever it constrains the code. A task or fault ID (`APP-*`,
  `BU-*`) may point at where the decision is recorded, with no story attached.
- **Safety reasoning keeps its explanation** (SF-1 to SF-4, anything that could
  leave a transmitter keyed), even at length. So does a non-obvious trap, such
  as a SwiftUI identity that unkeys the radio if it changes, in a line or two.
- **A claim about the library must be true of the pinned version.** Check it
  there rather than repeating what an older comment said.
- Doc comments open with one sentence saying what the thing is. Anything more
  is for a reader who will change the code.

A change that only touches comments must pass `scripts/comment-only-diff.py`
(against the base branch), which fails if any code changed. Keep such changes
out of PRs that change code.
