# Currawong — Development Plan

**Audience:** implementation agents executing one task at a time.
**Moved here 2026-08-21**, from `swift-hamvoip/docs/DEVELOPMENT-PLAN.md`, where
`APP-*` and `BLE-*` were Phases 4 and 5. The text of every task below is that
file's, unchanged but for the relative paths; the history of how they were
written is in the library repo's log, not this one.

## Why this file is here and not in the library

The plan was one document because the *requirements* are one document, and that
part has not changed: **`../../swift-hamvoip/docs/DESIGN-REQUIREMENTS.md` is
still the only authority for requirement IDs** — `FR-*`, `SF-*`, `PD-*`, `PT-*`,
`OQ-*`, `NG-*` — and this file cites them rather than restating them. Two plans
citing one requirements document is the split; two requirements documents would
be the drift the workspace `CLAUDE.md` already warns about.

What did not survive was keeping the *task list* there. Every app task is
executed in this repository, tested by `make test`, and closed by a commit in
this log — and the plan PR recording it went to a repository the work never
touched. That is one PR per app task in the wrong repo, and a task list nobody
editing the app has open.

**The layering rule is unchanged and is why this is safe:** Currawong reads the
library and never writes to it. The corollary now cuts both ways — the library's
plan does not carry the app's task list either.

**When an app task needs a library change** — and it often does; `BU-3` became
`RC-11`, and `BU-13`'s likely repair is in the audio-session category, which is
the library's since RC-11 — the task stays here and the library change gets its
own task, its own branch and its own PR *there*, cited from here by ID. The
seam between the repos is `NetworkClient` and a versioned SPM dependency; a task
that would blur it belongs in the library, not in a cast in the app.

## How to work

**Read `../../swift-hamvoip/docs/DEVELOPMENT-PLAN.md` §1 first.** It governs
here too, and is not duplicated: one task per branch (`task/<id>`), one PR, the
clean-room policy (LP-1, LP-2 — absolute, and it applies to app code as much as
to a parser), SPDX on line 1 of every Swift file, no network in unit tests
(AU-5), no third-party dependencies without a task that names one, no scope
expansion into the permanent exclusions, and the actor-reentrancy rule.

Four things are this repository's own, and `CLAUDE.md` here is the full list:

1. **The project file is generated.** `Currawong.xcodeproj` and
   `Sources/Currawong/Info.plist` are never committed. Change `project.yml`,
   then `make generate`.
2. **Everything works from the terminal.** `make generate && make build &&
   make test`, and `make test-macos`. No task may require opening Xcode.
3. **`CompositionRoot.swift` is the only file that may name a
   protocol-specific client.** A protocol type wanted anywhere else means
   `NetworkClient` is missing a capability, and that is a library task.
4. **The library dependency is versioned, never a path.** The commented-out
   path dependency in `project.yml` is for working on both sides at once and
   must not be committed swapped.

## What is a task here and what is not

`BRINGUP.md` tracks `BU-*` — **faults**: things that are supposed to work and do
not, including everything that has never been confirmed with a real radio, a
real accessory or a real handset. This file tracks **features**: things the app
should be able to do and cannot yet.

The distinction has earned its keep, because the two want different rules — a
fault is often found and fixed in one on-air session, and reviewing it in the
middle of that loop buys nothing (see `BRINGUP.md`, "How this work lands"). When
a fault turns out to want a feature, it becomes an `APP-*` row here and says so.

**Phase 4's task list is closed** (2026-08-21) and Phase 5's work shipped inside
it, under APP-5. Nothing below is open. What is open for this app is in
`BRINGUP.md`: `BU-7`, `BU-10`, `BU-13`, `BU-14`, and `BU-11` is a
decision rather than a defect. `SIL-1` — silent operating mode — is an app task
that has never been scoped; its row is still in the library plan's open list,
pointing here, and it will be written up in this file when it is taken up.

---

## Phase 4 — Currawong, the SwiftUI app ✅ TASK LIST CLOSED 2026-08-21

**The app is called Currawong** — a bird with a distinctive, far-carrying
call, locally notable in VK1. Trademark checked clear in class 9.

- **Repository:** a separate `currawong` repo (OQ-4) — this one — depending on
  `swift-hamvoip` via SPM. **The library repo stays library-only**, which as of
  2026-08-21 includes not carrying this task list.
- **Bundle identifier:** `au.charlesmartin.currawong`. Extensions extend it
  (`au.charlesmartin.currawong.liveactivity`). Keychain access group
  `$(TeamID).au.charlesmartin.currawong`.
- **Project generation:** **xcodegen** (`project.yml`), no checked-in
  `.xcodeproj`, per the repo's Apple development procedures.
- The app talks to `IAX2Client` **only through the `NetworkClient`
  protocol** — it must know nothing about IAX2, M17 or EchoLink specifics.
  If the app needs a protocol-specific type, that is a signal `NetworkClient`
  is missing something; fix it there rather than leaking the detail upward.

- **APP-1** — xcodegen scaffold: iOS 16+ app depending on swift-hamvoip via
  SPM; background modes `audio` + `bluetooth-central` (PD-2); CI via
  `xcodebuild test -destination 'platform=iOS Simulator,…'` from the CLI.
  ✅ **DONE** — `currawong` `19c6e3a`, CI in `30bfd61`.
- **APP-2** — Connect screen + on-screen momentary PTT (PT-1): press-and-hold
  button → `startTransmit`/`stopTransmit`; TX state banner; interruption
  handling — `AVAudioSession.interruptionNotification` and route change
  force `stopTransmit` (SF-3). ViewModel logic unit-tested against a fake
  `NetworkClient`. ✅ **DONE** — `currawong` `8f8b353`. SF-3 went further than
  this row asked: transmit also drops on backgrounding, on the view
  disappearing, and on the gesture being cancelled or dragged off the button.
- **APP-3** — TX visibility without unlock (SF-4): Live Activity showing
  TX/RX state, plus `MPRemoteCommandCenter` toggle-PTT fallback (PT-4).
  ✅ **DONE** — `currawong` `0f06adc` (PR #20), 2026-08-20; the app's
  deployment floor rose to iOS 16.2 with it. Written up below. The PT-4 half
  shipped early, under APP-5.
- **APP-4** — Settings: node list CRUD, watchdog timeout, stored in
  `UserDefaults`; secrets in Keychain. ✅ **DONE** — `currawong` `54bf219`
  (saved channels: a name, a mode, and that mode's fields; reorderable,
  deletable, selection remembered between launches, and the single-node
  build's key read once and migrated) and `c8063c3` (watchdog settable per
  node, 5–600 s, and it cannot be switched off). Operator identity —
  callsign, name, location — was later hoisted out of the per-channel
  settings to be app-wide (`ac2d264`, `dcf45b7`): one operator, not one per
  channel.
- **APP-5** — PTT input layer: BLE, accessory learn mode, remote command
  (PT-2, PT-3, PT-4). ✅ **DONE** — written up below. **This is also where
  Phase 5's BLE-1 … BLE-3 were delivered**; see the note under Phase 5.
- **APP-6** — Microphone permission, asked for explicitly (iOS). ✅ **DONE** —
  written up below. A fault rather than a feature, but it earned a task
  because the app could not bootstrap its own permission.
- **APP-7** — Directories and discovery: two browsers and one lookup.
  ✅ **DONE** — written up below.
- **APP-8** — Three modes through one seam: mode selection, per-mode connect
  forms, EchoLink in the app, and Codec2 embedded for M17. ✅ **DONE** —
  written up below.
- **APP-9** — Level meters and microphone gain. ✅ **DONE** — written up below.
- **APP-11** — Web Transceiver in the app — IAX-12's app half. ✅ **DONE** —
  `currawong` `8be0565`.
- **APP-12** — Settings: the portal login, the two stored accounts and the PTT
  accessory pane. ✅ **DONE** — `currawong` `a24f7f6`. The watchdog joined it
  afterwards (`f46b9d2`), hoisted out of the per-channel settings the way the
  operator identity was under APP-4.
- **APP-13** — The EchoLink proxy stops being a channel field. ✅ **DONE** —
  written up below.
- **APP-14** — One EchoLink password, and no write from a mode that has none.
  ✅ **DONE** — written up below. The open question in it had an answer, and it
  was the fault the maintainer was reporting from the other end.
- **APP-15** — The pane picker cannot be laid out off-screen. ✅ **DONE** —
  written up below.
- **APP-16** — The status panel leads with where the radio is pointed. ✅
  **DONE** — written up below.
- **APP-17** — The link button dials what the panel is showing. ✅ **DONE** —
  written up below.
- **APP-18** — The session pane shows the controls the state actually has. ✅
  **DONE** — written up below.
- **APP-19** — `Add channel` stops writing a blank channel to the list. ✅
  **DONE** — written up below, including why the title it was opened under was
  wrong.
- **APP-20** — Every pane gets the same column, and the sidebar its insets. ✅
  **DONE** — written up below.
- **APP-21** — The view layer is tested on both platforms, and the UI tests stop
  editing the operator's app. ✅ **DONE** — written up below.
- **APP-22** — `Add channel` puts a row in the list, provisionally. ✅ **DONE** —
  written up below. APP-19's rule with the feedback it was missing.

ℹ️ **APP-5 … APP-9 were written up after the fact**, on 2026-08-16, from the
app's commit history. APP-5 and APP-6 were cited by `currawong` commits with no
row here to cite; APP-7 … APP-9 are new identifiers given to work that shipped
without one. Numbering follows what those commits already claimed, so it is
**not chronological** — APP-7, APP-8 and APP-9 all landed before APP-6.

⚠️ **The app keeps a second list this plan does not own.**
`BRINGUP.md` tracks `BU-*` — *faults*, not features: things
supposed to work already that do not, found by trying to key a real radio.
They land straight on `main` in the app repo, no branch and no PR, until the
app is confirmed working on air. That is a deliberate suspension of §1.1 for a
loop that runs through an on-air session rather than through CI, and it is the
app's call to make. **Read that file before planning app work** — it is where
the live-validation state of all three modes actually lives, and one of its
items (BU-3) is a task for *this* repository: see RC-11.

### APP-3 — TX visibility without unlock (SF-4) ✅ DONE
**Delivered** in `currawong` `0f06adc` (PR #20), 2026-08-20. **Depends on:**
APP-2 ✅. This was the last unmet safety requirement; the app README's safety
table now says **Met** against SF-4.

**What was there before.** A full-bleed transmit banner (`TransmitBanner.swift`,
`TransmitStatusPresentation.swift`) outside the pane container, naming the input
that keyed and whether letting go will unkey. A stand-in, and the app README
says so: it is visible only while the app is on screen, which is precisely the
case SF-4 is not about.

**Why SF-4 exists.** A phone in a pocket, screen locked, transmitting — a stuck
open microphone into a repeater that the operator cannot see and other
operators cannot key over. The watchdog (SF-1) bounds how long that lasts; SF-4
makes it visible before the watchdog fires.

**Shape of the work**, with the constraints that are already known:

- A **widget extension target** in `project.yml`, bundle identifier
  `au.charlesmartin.currawong.liveactivity` — already reserved by the OQ-3b
  resolution, so no naming decision is outstanding.
- **ActivityKit is iOS 16.1+, and the deployment target was iOS 16.0.**
  ✅ **DECIDED 2026-08-16 — raise the floor.** The maintainer's call: raise the
  app's minimum rather than scattering availability guards through the call
  sites for versions nobody is on. **The floor the implementation settled on is
  iOS 16.2, not 16.1** — `ActivityContent`, `update(_:)` taking an
  `ActivityContent`, and `end(_:dismissalPolicy:)` are all 16.2, and those three
  are exactly what keeps the activity from displaying a stale transmit state. So
  the floor is what the code calls, not the framework's own minimum: 16.2, set
  in `project.yml`. **The library's own floor stays at iOS 16.0** — nothing in
  `swift-hamvoip` needs ActivityKit, and an app-driven bump to a protocol
  library would be the tail wagging the dog.
- **macOS has no Live Activities.** The macOS build must still compile and
  test; `make test-macos` is part of the definition of done, not an
  afterthought.
- **PD-4 still forbids CallKit**, which is the other way an app gets
  lock-screen presence. It is not an option here, and this row is not a route
  back to it.
- Updates come from the app process, which stays alive during a session under
  the `audio` background mode (PD-2). **No `voip` background mode, and no push
  entitlement** — if the design appears to need either, stop and report it.
- **The stale-state hazard is the real risk.** A Live Activity still showing
  TX after transmit stopped is worse than none at all: it is a safety display
  that lies. It must end on every path that ends transmit — release, watchdog
  expiry (SF-1), BLE loss (SF-2), interruption or route change (SF-3),
  disconnection, and app termination. Whatever the implementation, the test
  that matters is that each of those paths is driven and the activity is
  observed to end.

**Done when:** transmit state is visible on a locked iPhone, it ends on all
six paths above, the macOS build and tests are unaffected, and the README's
safety table can say **Met** against SF-4.

⛔ **Never seen on a locked iPhone, and the case it exists for has never been
staged** — a BLE accessory keying a backgrounded app. Apple documents
`Activity.request` as a foreground operation, which that case is not. Tracked
app-side as `BRINGUP.md` `BU-10`, not here. If a device refuses
the request, the fallback is that the activity becomes connection-scoped rather
than transmit-scoped — a change confined to `RadioSession.desiredActivity` in
the app.

### APP-5 — PTT input layer: BLE, learn mode, remote command ✅ DONE
**Delivered** in `currawong` `cd2a7da` ("APP-5 (partial)") and completed in
`c8063c3`. Written up 2026-08-16.

`RadioSession` conforms to `PTTSink`, so all three input paths — on-screen
button, Bluetooth accessory, headset/remote button — reach **one** release
path rather than three. That is the design point: a key has one way to be let
go of, whichever thing keyed it.

- **PT-2, BLE.** `BLECentral.swift` (a protocol seam over CoreBluetooth, so
  the state logic is testable with a fake central), `CoreBluetoothCentral.swift`
  (the real one), `BLEPTTController.swift` (scan, connect, auto-reconnect).
- **PT-3, learn mode, no device whitelist.** `PTTMapping.swift` and
  `AccessoryView.swift`: scan, press, release, press again, release again, and
  the app records which (service, characteristic, payload) pairs fire on press
  versus release. **It refuses an accessory it cannot learn** rather than
  storing a mapping that would key and never unkey — which is the whole reason
  learn mode exists instead of a device list.
- **PT-4, remote command.** `RemoteCommandPTT.swift`. Off until switched on,
  **latching rather than momentary** — the honest semantics for a button the
  app cannot see the release of — and it says so wherever it can key the radio.
- **SF-2 is met and is deliberately blunt:** every disconnection drops
  transmit unconditionally, before the reconnect logic and before anything is
  awaited, whether or not the accessory was the input holding the key.

Tests: `BLEPTTControllerTests`, `RemoteCommandPTTTests`,
`RadioSessionPTTSinkTests`, with fakes in `PTTFakes.swift`.

⛔ **Never exercised with a real accessory.** Everything above is tested
against a fake central. Learn mode against actual hardware — a commercial PTT
button, a headset — is on-air-style validation and belongs in
`BRINGUP.md` as a `BU-*` item; it is not tracked here, and the
app repo owns that file.

### APP-6 — Ask for the microphone ✅ DONE
**Delivered** in `currawong` `1ecc9e1`. A fault with a task number because the
app could not get out of it on its own.

On iOS the app could never transmit: PTT failed on the first press and every
press after with "could not construct an `AVAudioConverter` for the requested
PCM formats", and Currawong did not appear under Settings ▸ Privacy ▸
Microphone at all. **One deadlock, two symptoms.** iOS shows the microphone
prompt when an app first *touches* the microphone — installs a tap, starts the
engine. Setting the session category and activating it does not count, so
`configureSession()` never triggered it. Until permission is granted the input
node reports a sample rate of 0, and `AudioPipeline.startCapture` builds its
converter from that rate and throws before ever reaching `installTap`. So the
app never touched the microphone, so it was never asked about, so the rate
stayed 0.

The fix is to ask explicitly, which is the only way out of the cycle.

**Related but distinct:** the 0 Hz converter failure also had an ordering
cause, fixed separately as `BU-1` in the app repo and confirmed on air
2026-08-11. Read the two together — `BU-1` is why the pipeline is built lazily
after activation; APP-6 is why there is a permission to activate under.

### APP-7 — Directories and discovery ✅ DONE
**Delivered** in `currawong` `c285b61` (branch `task/app-ux-discovery`), with
the source research in `DISCOVERY.md` (2026-08-16). Written up
after the fact, as IAX-8b was: the work merged while Phase 4 still listed only
APP-1 … APP-4.

Three modes, three shapes of answer — and the asymmetry is the decision, not
an omission:

- **EchoLink — a station browser.** Nothing in the library resolves a callsign
  to an address, so the directory listing *is* how a node is found. Built on
  EL-6 and EL-11; `StationDirectory`, `StationBrowserView`. Opens a directory-only
  session that contacts no node and transmits nothing.
- **M17 — a reflector chooser.** Host names are typeable, but the published
  list ran to 125 reflectors when read. Source is the M17 Project's published
  `M17Hosts.json`; the underlying data is DVRef's under **CC BY 4.0**, which
  requires attribution — carried in the Reflectors pane and the app README.
  `M17HostFile`, `HostFileReflectorDirectory`, `ReflectorBrowserView`.
- **AllStarLink — a lookup, deliberately not a browser.** `NodeLookup.swift`:
  `AllStarLinkNodeLookup` + `NodeLocator`, a button beside the node number on
  the connect form.

**Why AllStarLink got no browser — settled, do not re-litigate.** Two
independent reasons, both established by the DISCOVERY.md survey:

1. **The public bulk lists do not carry addresses.** `allstarlink.org/nodelist/`
   is a searchable web page with no documented export endpoint; `astdb.txt` is
   metadata only (number, callsign, description, location). The real
   number→IP list is `rpt_extnodes`, which only *registered nodes* pull and
   which is not a public endpoint. A browser built from what is public could
   not offer the one field the connect form needs, and building one from the
   web page would mean scraping a human-facing page — which the DVRef-style
   norm recorded in DISCOVERY.md argues against for the M17 data and which is
   no better manners here.
2. **It is the wrong shape for the operator.** A node number is what gets
   quoted on the air, so the operator already has it; what they do not have is
   the address behind it, and for a node on a dynamic address they cannot. So
   `https://stats.allstarlink.org/api/stats/<node>` — public, unauthenticated,
   one node per request — answers one question about one node rather than
   offering the whole register to scroll.

The rationale also sits in the doc comment on `NodeLookup` so it is found from
the code, not only from here. Three outcomes are distinguished because the fix
differs: no such node, listed but never registered, and directory unreachable.
The host field stays editable — a private node is not listed at all and its
owner hands out the address directly, so the lookup is an offer, not a gate.

**Left on the table, knowingly:** the same response carries `keyed` and a
`linkedNodes` tree, neither of which is read. "Is it keyed right now" is the
one that might earn its place next to the summary line; it is not a task yet.

**What this did *not* settle: Web Transceiver — OQ-10, resolved 2026-08-17 and
delivered the same day as IAX-12.**

### APP-8 — Three modes through one seam ✅ DONE
**Delivered** across `currawong` `f0c74c9` (AllStarLink or M17), `4bc870c`
(M17 support: codec and mode selection), `54bf219` (three modes, and panes
instead of one long screen) and `1346058` (EchoLink, with EL-12 proxy
discovery in the app). Written up 2026-08-16.

**The seam held.** Three protocols reach the app through one
`RadioCore.NetworkClient`, and `CompositionRoot.swift` is still the only file
that names a concrete client — which is the property Phase 4's preamble asks
for, now tested rather than asserted (`CompositionRootTests`,
`RadioModeTests`). What each mode asks the operator for differs enough that
the connect form changes shape with the mode — a node number and a secret, a
reflector module, or a proxy plus a node address and an account password — and
`RadioMode` is where that fans out.

**Codec2 is built by the app, not shipped by the library** (`7a2ac94`,
`5b2e043`, and `CODEC2.md` for why). `Codec2.xcframework` is
7.6 MB of LGPL-2.1 binary, is not in version control, and the app's `make`
targets build it on first use. FR-2.4 and LP-4 are satisfied by dynamic
linking, which is also what keeps OQ-6 open rather than decided.

✅ **No longer true, twice over.** APP-27 switched the M17 path to the
library's pure-Swift `M17Kit.WeebillVoiceCodec`, and **APP-31 removed the
XCFramework, the app's `Codec2Codec` conformance and the whole build path** —
so the app now ships no LGPL code, LP-4 has nothing here to constrain, and OQ-6
is avoidable rather than open. FR-2.4 is unchanged: an M17 stream frame still
carries Codec 2 3200. See `CODEC2.md`, which is now the record of the removal.

**A caution on screen for M17 only, and that asymmetry was deliberate.** When
this shipped, M17 had never carried audio anywhere, so the mode picker said so;
EchoLink carried no warning even though it had not yet run from the *app*,
because its whole path had run from the library's CLI. "Nobody has heard how
this sounds" is something an operator can act on; "it worked from the CLI" is a
fact about the state of the project, and a caution on two modes out of three is
a caution nobody reads.

✅ **Resolved since, in two steps.** The caution came down in `currawong`
`7f7d92c` (2026-08-16, the same evening receive was proven): a warning on a
mode whose receive path the operator can hear working is a warning they learn
to dismiss, and the app has exactly one user, who knows the project's state
better than any label. `isValidatedOnAir` went with it rather than lingering
as a property nothing reads. Then M17 transmit was confirmed heard on
2026-08-17 (see §2), so nothing the caution guarded remains unproven.

### APP-9 — Level meters and microphone gain ✅ DONE
**Delivered** in `currawong` `e754084` and `4734f13`. Written up 2026-08-16.
`AudioLevel.swift`, `LevelMeterView.swift`, tests in `AudioLevelTests`.

Peak meters for transmit and receive, scaled in dB with the good/hot/clipping
zones marked, because "am I too quiet?" is otherwise a question only a stranger
on the air can answer. Distinct from **AU-4**, which is the library's automatic
levelling of *received* audio; this is the operator's view of both directions,
plus a control over the transmit side.

Three decisions worth not re-making:

- **The gain scales captured samples rather than the microphone.** iOS does not
  let an app change the built-in microphone's own level — `inputGain` is not
  settable there — so the control applies 0 to +30 dB to the samples, hard
  limited so a loud syllable flat-tops rather than wrapping to a click.
- **Fixed gain, not an AGC.** A compressor would pump room noise up between
  words, which on a repeater is antisocial in a way the operator cannot hear
  from their own end.
- **It sits with the meters, not on the connect form.** The gain belongs to the
  phone rather than to any channel, and the form locks its fields while a link
  is up — which is the only time an operator can tell what to set it to.

### APP-11 — Web Transceiver in the app ✅ DONE
**Depends on:** IAX-12 ✅ (library `v0.5.0`), APP-8 ✅. **Where:** `currawong`.
(There is no APP-10; the number was skipped when this task was opened in the
2026-08-17 status table.)

The library half is done: `IAX2Destination` gained `callingNumber` and
`callingName` (IAX-12), and `hamvoip-cli iax2` reaches a WT-enabled node with
nothing but an AllStarLink portal account — `../../swift-hamvoip/docs/CLI.md` §11 is the
walkthrough. The app cannot: its AllStarLink form asks for a node secret,
which is precisely the thing a WT operator does not have. An operator with
only a portal account still cannot use Currawong to reach a node.

Scope:

- **Raise the dependency floor to `v0.5.1`.** `from: 0.4.0` already resolves
  forward, but the WT fields exist only from `v0.5.0`, so the manifest should
  say what the code requires. The bump also carries the SF-1 reentrancy fix —
  a safety fix worth taking even if the WT form waits, so refreshing
  `Package.resolved` should not sit behind this task if it stalls.
- **A credentials variant of the AllStarLink mode, not a fourth mode.** WT is
  the same protocol to the same nodes; `RadioMode` stays three-wide.
  `NodeSettings` grows the WT fields and the connect form changes shape with
  them, the way APP-8 already has it change per mode.
- **Credentials:** the WT parameter mapping (shared username/password pair,
  extension, token carried in CALLING NAME) is in `../../swift-hamvoip/docs/CLI.md` §11. Decide
  what belongs in `NodeSettings` versus entered per session; the token is not
  a node secret and does not belong in the Keychain slot that holds one.
  APP-12 is where the token is obtained and stored; this task consumes it.
- The app README and `BRINGUP.md` catch up as part of the task.

### APP-12 — Settings: accounts and the PTT accessory ✅ DONE
**Depends on:** IAX-13 (portal login), APP-5 ✅ (the accessory layer exists).
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-17.

One app-level settings screen, three panes:

1. **AllStarLink portal login → WT token.** Callsign and portal password in,
   token out through IAX-13's seam, token into the Keychain — `SecretStore`
   grows a slot, because the token is a stable credential (OQ-10), not a
   nonce. The portal password need not persist: default to discarding it
   after a successful fetch and re-prompting on `login failed`; retaining it
   for silent re-fetch is a decision to make inside the task. Surface the
   three typed failures distinctly.
2. **EchoLink account.** The validated callsign/password pair moves from
   per-connect entry to a stored account beside the app-wide operator
   identity (`OperatorIdentity` is the anchor); Keychain for the password.
   OQ-1b binds the copy: the pane says what the account is for and no more.
3. **The PTT accessory.** `AccessoryView` (PT-2/3/4, BLE-3) mounts here —
   connection state, learn mode, the mapping — so accessory setup stops
   being something found mid-session.

Sequencing against APP-11: APP-11's connect form is best fed by APP-12's
stored token, so prefer IAX-13 → APP-12 → APP-11 — or land APP-11 first
accepting a pasted token, and let APP-12 replace the paste.

### APP-13 — The EchoLink proxy stops being a channel field ✅ DONE
**Depends on:** EL-12 ✅ (library `v0.4.0`), APP-8 ✅, APP-12 ✅.
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-19.

A phone cannot reach an EchoLink node directly, so FR-3.3 makes a proxy
mandatory — and Currawong currently models it as three fields of a *channel*:
`NodeSettings.host`, `.port` and `.proxyPassword`. That is the wrong owner, and
it has already produced a fault.

**The fault.** `ProxyPicker.sourceProxyIfNeeded` fires only when `host` is
empty, and `RadioSession.connect()` persists the validated channel. So the first
EchoLink connect writes whichever stranger's machine happened to answer quickest
*into the channel, permanently*. Every later connect goes back to that one
proxy and never probes again — it is very likely taken by then, and the app is
holding a single-user public resource by name. The connect form's own copy tells
the operator to use public proxies briefly; the storage layer quietly does the
opposite.

**The other half.** A private proxy is the answer for sustained operating (see
the EL-12 note and `../../swift-hamvoip/docs/CLI.md` §12), and it is exactly the thing an operator
sets up *once*, for their whole station. Asking for it per channel, inside a
collapsed disclosure group on the connect screen, puts the one durable proxy
setting in the least durable place in the app and repeats it per channel.

Two facts already in the tree say `host` was never channel state for EchoLink:
`NodeSettings.isSamePlace(as:)` compares `peer` and `node` for `.echoLink` and
ignores the host, and `secretAccount(for:)` returns `echolink:<callsign>` with no
host in it. The field is vestigial, and it is persisted anyway.

So: **one app-wide private proxy, or an ephemeral public one, and neither of them
lives in a channel.**

| | Where it lives | Lifetime |
|---|---|---|
| Private proxy host and port | app-wide settings, `UserDefaults` | until the operator changes it |
| Private proxy password | **Keychain** | as above |
| Public proxy (found by probe) | in memory, on the picker | one sitting — released at teardown |
| Nothing | the channel | — |

Scope:

- **`EchoLinkProxySettings`** — an app-wide value beside `OperatorIdentity` and
  `TransmitTimeout`: host, port, and `isConfigured` meaning "a private proxy is
  set". `SettingsStore` grows `loadEchoLinkProxy()` / `saveEchoLinkProxy(_:)`
  under its own key.
- **The private proxy's password goes in the Keychain**, not `UserDefaults`.
  `NodeSettings.proxyPassword`'s own doc comment already flags the discomfort —
  an operator running a private proxy would be storing its password less
  carefully than their account password. Moving it is the chance to stop that.
  `PUBLIC` is a protocol literal, not a secret, and is not stored at all.
- **`EchoLinkProxyRoute`** — the app-vocabulary triple (host, port, password) a
  session actually tunnels through, resolved at the point of use and passed to
  the link factory and the station directory rather than read off the channel.
  Resolution order: private if configured → the current public lease → probe.
- **Delete `proxyPassword` from `NodeSettings`**, and clear `host`/`port` for
  `.echoLink` in `validated()` and at decode, so the fault cannot recur through
  a path that persists a draft. `host` and `port` stay in the type — the other
  two modes dial them; EchoLink joins `node` and `module` as a field its mode
  ignores, which is the union trade-off the type already documents.
- **Migration, and it has to be right.** Existing channels have a proxy baked
  in. A `proxyPassword` other than `PUBLIC` means the operator configured a
  private proxy — the old form defaulted to `PUBLIC`, so anything else was typed
  — so lift host, port and password out of the stored blobs into the new app-wide
  setting and the Keychain. Read as raw JSON, the way `loadIdentity()` and
  `loadTransmitTimeout()` already harvest hoisted fields; the same reason
  applies, `NodeSettings` no longer has the property.

  `PUBLIC` itself is weaker evidence than it looks, and the task should not
  pretend otherwise: it is the *definition* of a public proxy rather than the
  mark of a probe, so a private host whose owner left the password at the default
  is indistinguishable from a captured one. Drop both. The two mistakes are
  different sizes — a dropped private host costs one field re-typed in Settings,
  where adopting a captured public proxy as the operator's own station
  infrastructure would make this task's fault permanent and invisible.
- **The public proxy becomes a lease.** `ProxyPicker` holds the one it found for
  the sitting rather than writing it into the form, and releases it when the link
  is torn down, so the next session probes again. Deliberately *not* released
  between a directory refresh and the connect that follows: those are one sitting
  and one proxy, and re-probing there would take a second stranger's machine to
  do one operator's work. The library already tears the session itself down
  correctly — `EchoLinkClient.releaseSession()` sends the RTCP farewell, then
  `CLOSE`, then closes the transport — so this task adds no protocol work.
- **UI, and it is the point of the task.** The private proxy moves to the
  settings screen's EchoLink pane, beside the account it sits next to
  conceptually. The connect form's proxy drawer stops being three editable
  fields and becomes status — which proxy this session is using, why it was
  picked, and a "find another" button for when it has gone away. Connecting and
  refreshing the directory already source a proxy on their own (`RootView`,
  `StationBrowserView`); after this there is no field to fill in and no step to
  perform.
- The app README and `BRINGUP.md` catch up as part of the task.

**Not in scope:** more than one private proxy. One is app-wide on the same
reasoning that made the EchoLink account app-wide — the Keychain has filed it
per callsign since EL-10 — and a club operator with access to two proxies is a
case to answer when it appears, not to design for now.

**Done when:** an operator with no proxy configured connects to `*ECHOTEST*`
twice in one run and to a station on the next launch, and never sees a proxy
field or presses a proxy button; a private proxy entered once in Settings is
used by every EchoLink channel and its password is in the Keychain; a channel
saved by the current build comes forward with its private proxy intact and its
public one discarded; and no stored channel blob contains a proxy host.

✅ **Landed 2026-08-19/20** in `currawong` `19cc12b` and `58e5e2b`. The proxy is
`EchoLinkProxySettings`, edited on the settings screen and filed in the Keychain
under `EchoLinkProxySettings.passwordAccount`; `NodeSettings.host` is documented
empty and unused for EchoLink and dropped on decode when `mode.usesProxy`, so a
channel written by an older build cannot carry a proxy forward. Covered by
`EchoLinkProxyTests` and `ProxyPickerTests`. **The status line above said OPEN
until 2026-08-21** — the work had been done for two days, which is the sort of
thing that makes an agent pick the task up a second time.

### APP-14 — One EchoLink password, and no write from a mode that has none ✅ DONE
**Depends on:** APP-8 ✅, APP-12 ✅, BU-9 ✅.
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-21.

`RadioSession.connect()` branches on `usesWebTransceiver` and nothing else. The
Web Transceiver arm deliberately leaves the node-secret slot alone — its comment
explains that writing an empty secret would *delete* the secret of every channel
sharing that account string. The `else` arm then does exactly that for every
other channel, M17 included.

M17 has no secret. `ConnectFormView` says so on screen — "M17 reflectors are
unauthenticated. Your callsign identifies you." — and its code comment says
there is "no account and nothing to put in the Keychain". So the form and the
storage layer disagree, and the storage layer is the one that runs: connecting
to a reflector writes an empty string to `m17:<callsign>@<host>:<port>/<module>`,
a slot nothing ever reads.

**Why a harmless write is worth a task.** It is a write that exists only to
fail. It failed for the whole of 2026-08-21's session against `M17-CBR`, and the
alert it raised — "the secret was not stored" — is the *same* alert whose
queue-rather-than-assign fix is documented on `RadioSession.present(title:message:)`:
it once swallowed the real connection error behind a cosmetic one. A cosmetic
alert on the happy path of a mode that has no secrets is that hazard rebuilt.
The keychain failure that surfaced it was a stale unsigned build, not a defect —
but a correct build hides the write rather than making it right.

**Check EchoLink while in here, and decide rather than assume.**
`secretAccount(for:)` returns `echolink:<callsign>` for `.echoLink`, which is the
same app-wide account APP-12 moved the password to. `connect()` therefore writes
the form's in-memory `secret` back over the settings screen's password, and
`RadioSession` holds two separate copies of that one item — `secret`, loaded via
`secretAccount(for:)`, and `echoLinkPassword`, loaded via
`NodeSettings.echoLinkAccount(for:)`. They round-trip today. Whether they can be
made to disagree — by changing the callsign, or by a failed read defaulting to
`""` and then being written back — is the thing to establish. If they can, that
is a lost password, not a cosmetic alert.

**Shape of the fix.** The question the branch asks is not "is this Web
Transceiver?" but "does this channel have a secret, and whose is it?" — which is
a property of the mode, and belongs next to `secretAccount(for:)` in
`NodeSettings` rather than inline in `connect()`. AllStarLink owns a per-channel
node secret; EchoLink owns an app-wide password that the *settings* screen
writes; M17 and Web Transceiver own nothing.

**Not in scope:** removing the M17 case from `secretAccount(for:)`. It costs
nothing, and a mode that never writes has no migration to perform.

**Done when:** connecting an M17 channel performs no Keychain write and raises
no alert; an AllStarLink channel still stores its node secret and a Web
Transceiver channel still stores only its token; the EchoLink question above is
answered in the PR with a test behind whichever answer it has; and `make test`
and `make test-macos` are green.

✅ **Landed** in `currawong` PR #32, 2026-08-21, with the shape this entry
prescribed: `NodeSettings.SecretOwnership` — `channel`, `appWide`, `none` — beside
the account strings.

**The EchoLink question had an answer, and it was worse than the lost password
this entry braced for.** The two copies could be made to disagree three ways, and
the third was the fault the maintainer was reporting from the other end the same
day: *"I don't think the EchoLink password adding to the directory list is
working."*

`StationBrowserView` asked for `session.secret` — the *channel's* secret — while
the settings screen wrote `echoLinkAccountPassword` and mirrored it into `secret`
only `if settings.mode == .echoLink`. So the ordinary path (type the password in
Settings, where the default selected channel is AllStarLink; open Stations; press
Refresh) sent the directory server an **empty string**, and the pane said "Enter
your EchoLink account password" while Settings said "Stored in the Keychain". A
relaunch appeared to fix it, which is the intermittency that shape produces. With
a draft switched to EchoLink, `secret` held the *node secret*, which went to the
directory server as an account password and came back `login rejected` — which
reads as "my password is wrong".

The mirror is gone. `echoLinkAccountPassword` is the only copy, connecting reads
it and never writes it, and which password the browser sends is now
`RadioSession.directoryRequest` so a view has nothing to pick wrongly.

**Three smaller faults in the same path**, each fixed here: the directory login
sent the callsign **as typed** while the QSO path uppercases through
`identity.validated()`, so a lower-case callsign authenticated for a call and
could be rejected for a browse; the password was stored untrimmed, so a pasted
trailing newline passed every "Stored" indicator and then failed the digest at
the server; and the empty-state copy sent the operator to the connect form for a
field APP-12 had moved to Settings.

**On the M17 half:** the test asserts on the fake store's *write log*, not its
contents. An empty write is a removal, so writing `""` to an empty slot left the
contents unchanged — which is exactly why a suite that only read them never saw
this.

⚠️ **Left open, and not a fault of this branch:** editing the callsign moves the
account string with no migration, so a password saved as `VK1XYZ` is orphaned by
adding `/P`. That is a decision about migration.

⚠️ **Also found, and not the app's:** the maintainer's private EchoLink proxy
closes the stream on OPEN — identically for the right proxy password, a wrong one
and `PUBLIC` — so the Stations pane fails while the app is pointed at it whatever
this task does. The account password itself is good: `hamvoip-cli echolink
--list --auto-proxy` fetched **6305 stations** with it through a public proxy.

### APP-15 — The pane picker cannot be laid out off-screen ✅ DONE
**Depends on:** nothing. **Where:** `currawong`. **Raised by:** the maintainer,
2026-08-21, driving the app.

The split layout's detail column is rigid — status panel, level meters, a PTT
button with a `minHeight`, and since `be3e1e4` a link button — so a window
shorter than the column overflows. A `VStack` does not shrink a rigid child: it
**centres** what it could not fit, so the column spills off *both* edges and
whatever is first in the stack goes off the top. That was the pane picker, which
is the only way off the Reflectors pane. Reported twice, both times as some
version of "no way out of this situation".

**It had already been fixed twice, and regressed twice.** Both fixes were a
number or an alignment holding a rigid column against a window that can be any
height: first moving the picker to the top of the stack, then `alignment: .top`
plus `minHeight: 620`. The second held until `SessionLinkControl` added a button
row to the session pane on 2026-08-17 and nobody re-measured the 620, which had
been chosen on 2026-08-16. **The button renders only when there is a
`lastConnectedName`**, so a fresh launch fit and a launch that had connected to
anything did not — the bug was invisible until the app had been used, which is
why it survived a release and two rounds of driving.

**The fix is to stop measuring.** A toolbar item cannot be laid out off-screen by
the column's overflow, at any window height, with any future session-pane
content. macOS is also where a view switcher belongs. iPad keeps the inline
picker: it shares this layout but its windows do not get short enough to
overflow, and `.principal` competes with the navigation title there.

**Not in scope:** making the detail column scroll. The status panel and the
button that ends a transmission must not be scrollable away while a transmission
is running, which is why the column is not a scroll view — that reasoning is
unchanged and is recorded on `detailColumn`.

**Still open underneath this:** `.reflectors`, `.stations` and `.setup` have no
`ScrollView` of their own, where `.connect` and `.keypad` do, so their content
is still clipped by a short window. Nothing load-bearing is in the clipped
region now, but a pane cut off mid-list reads as a rendering fault.

**Done when:** the switcher is reachable at every window height the OS permits,
including one shorter than the session pane; a test drives the app at a short
window size and finds it; and `make test` and `make test-macos` are green.

### APP-16 — The status panel leads with where the radio is pointed ✅ DONE
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-21, driving the app.

The panel led with the *connection state*, so it said "Connected" in bold without
ever saying connected to what. The answer was in the channel list beside it —
and in the compact layout the channel list is a different tab, so the answer was
nowhere.

Laid out like a rig's front panel: the destination is the headline the way a VFO
frequency is, with the mode in a small box beside it ([M17] where a rig shows
[FM] / [SSB] / [DMR]), reusing the channel list's capsule so a channel reads the
same in both places. A new `NodeSettings.addressDescription` supplies the line
under it and deliberately ignores the operator's name — a channel called "Sunday
net" still has to say where it goes, and an unsaved edit stays visible because
the name holds still while the address changes.

Two lines stopped earning their space. **The transmit watchdog** is a setting,
not a state: APP-12 moved it to the settings screen and the panel only restated
a number that cannot change while it is being read. **The codec** is worth
knowing once, on first contact with an unfamiliar node, and is stale the moment
the link drops — it now rides on the address line while connected. The two
*events* stayed, because "why did the link just go away" is asked at the moment
it appears and is invisible from anywhere else.

The PTT button's 190-point floor was chosen for a thumb; macOS takes 120.

✅ **Landed** in `currawong` `37e039f`.

### APP-17 — The link button dials what the panel is showing ✅ DONE
**Depends on:** APP-16 ✅. **Where:** `currawong`. **Raised by:** the maintainer,
2026-08-21, driving the app.

The session pane's link button was built from `lastConnectedChannel` and
restored it before dialling. So selecting a channel moved the status panel and
left the button naming the previous one: the pane showed `M17-432 H` above a
button reading `Reconnect to M17-CBR A`, and pressing it dialled the second. **A
control that keys a transmitter must not disagree with the thing above it about
where.**

It follows the selection now. The word still distinguishes the two cases — the
same channel says "Reconnect", a different one says "Connect" — and both dial
what the panel shows. The affirmative action is prominent; Disconnect stays
bordered, because a second filled slab under the PTT would compete for the
glance SF-3 wants spent on transmit state.

**This reversed a documented decision, and the premise is what changed.** The
old wording existed because a plain Connect here would have been a second entry
point to fields the operator could not see from this pane. APP-16 put the
destination, its address and its mode directly above the button.

`RadioSession.restoreLastConnectedChannel()` is now unused in `Sources/`. Its
tests are kept with a note; delete both when the next task passes through.

✅ **Landed** in `currawong` `04209e8`, together with a test-hygiene fix:
`ChannelListContextMenuTests` hosted a real `NSWindow` and called
`orderFrontRegardless()` without ever closing it, so every `make test-macos` run
threw a 480×480 panel showing a channel list and the word "detail" over whatever
was in front. It was reported twice as a bug in the *app* before being
recognised as the test — the window belongs to the test host, which is also
called Currawong. It is positioned off the display now, which is what the class
comment already claimed by saying it runs headless. **Closing it is not the
fix**: `close()` starts an `_NSWindowTransformAnimation` that over-releases once
the hosting view goes away, crashing the bundle with a SIGSEGV attributed to
whichever unrelated test held the run loop.

### APP-18 — The session pane shows the controls the state actually has ✅ DONE
**Depends on:** APP-15 ✅, APP-16 ✅, APP-17 ✅.
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-21, driving the app.

The pane shows every control for every state, so most of it is dead at any given
moment. That is also the root cause APP-15 worked around rather than removed:
the detail column is rigid and tall because it is the *union* of two modes rather
than either one.

**The organising idea is a rig's display.** One region is always there and
always current; the controls around it change with what you are doing. So: the
status panel never hides, and everything else earns its place by state.

1. **Disconnected** — no level meters and no PTT button. A large PTT slab
   reading "Connect to a node first" is a control that advertises itself and then
   refuses, and it pushes the mode chooser and the connect form off the bottom,
   which are the only things an operator can act on before a link exists. The
   form becomes the pane, not a thing to scroll to.
2. **Connected** — no connect form. It is already `isEditable: connection ==
   .disconnected`, so it is a read-only wall of fields, and APP-16 moved the one
   useful thing in it (where we are pointed) into the status panel.
3. **The accessory row moves into the status panel as an indicator**, and its
   *configuration* moves to the settings screen. The row's own rationale — "is
   my PTT fob still connected?" is asked from the screen you are looking at while
   transmitting — is better served by the panel than by a row, and it is the
   configuration that never belonged here.

**The accessory indicator needs three states, not two.** Nothing configured
(dim); configured and connected (solid); **configured and lost (loud)**. The
third is SF-2 — BLE link loss must drop transmit — and an operator whose fob has
just dropped needs to know why their PTT stopped working. A greyed icon cannot
carry that, and carrying it is the whole reason the row exists.

**Switch on `.connecting`, not `.connected`**, or the layout changes twice for
one action and the second change lands while the operator is watching for the
link to come up. Animate it, and keep the status panel anchored at the top: if
the display stays put and the region below it changes, it reads as a mode
change; if everything shifts, it reads as a glitch.

**The hazard to test, because it stops being belt-and-braces.** A link that
drops mid-transmission now removes the PTT button from the hierarchy under a
held finger. `PushToTalkButton` already ends with
`.onDisappear { onRelease(.viewDisappeared) }` for exactly this, but under this
task that path becomes load-bearing rather than a backstop, and needs a test that
drops the link while keyed and asserts the release.

**Not in scope:** putting the connect form behind the pane picker while
disconnected. Adding a click to reach the thing most needed is the problem, not
the fix. APP-15's toolbar picker stays either way — a view switcher belongs in
the toolbar regardless of whether the column still overflows.

**Done when:** a disconnected pane shows the status panel, the connect button and
the form with no scrolling at the default window size; a connected pane shows the
status panel, the meters and the PTT with no form; the accessory indicator
distinguishes its three states and its configuration is on the settings screen; a
link dropped while keyed still releases, under test; and `make test` and
`make test-macos` are green.

✅ **Landed** in `currawong` PR #27, 2026-08-21. `make test-macos` is 600 tests,
1 skipped, 0 failures; `make test` is green.

**Both states were driven on screen, and the connected one on air.**
Disconnected: the status panel, a prominent `Connect to M17-CBR A` above the
fold, then the form — no meters, no PTT slab, no scrolling to reach the mode
chooser. Connected to `m17-cbr.charlesmartin.au` module A and keyed by hand:
the status panel (destination, `module A · Codec2 3200`, `Audio in`, and the
accessory light reading `No accessory`), the two meters with their gains, the
PTT slab, Disconnect — **and no form anywhere**, with the pane picker down to
`Reflectors | Settings`. An observer linked to the same module as a second
callsign printed `RX VK1CPM (stream 0x0745)` and `RX VK1CPM ended — end of
over`, so the over that pane keyed was heard and its *end* was seen.

An incidental benefit: BU-11's empty AutoFill panel is a popup anchored to the
first text field of the form, so while connected there is no form and no panel.
Counted at zero level-101 windows on the connected screen.

Three things are worth knowing beyond the entry above.

**The decision is a value, not a comparison written twice.** The two halves are
made in different files — `SessionPane` owns the meters and the PTT button,
`RootView` owns the connect form and the pane picker — and they are complements,
so they are both read off one `SessionPaneLayout`. A test asserts that exactly
one of the two shows in every connection state, which is the way they would
otherwise drift: a state showing both, or neither.

**The picker drops `Connect` while a link is up**, rather than keeping a pane
that would render greyed fields. The existing resolve-on-read selection made this
nearly free — the stored choice comes back when its pane does, so connecting
moves the picker on and disconnecting brings it back to where the operator left
it. This is *not* the excluded item: the form is still not behind a click while
disconnected, which is what "not in scope" ruled out.

**The accessory sheet is gone with the row.** `AccessoryView` — a
`NavigationStack`, a title and a Done button around `AccessoryPane` — existed
only for the row to present on iPhone, and APP-12 had already put the
configuration on the settings screen. It had no caller left, and it took with it
the `isTransmitting` flag both it and `SettingsView` carried, which was always
`false` at every remaining call site.

**On the hazard:** the model gets there first. A peer hang-up runs
`handleLinkLoss(reason:)`, which ends transmission with `.disconnecting` *before*
the connection state reaches `.disconnected` and the button leaves the screen —
so `onDisappear` fires into an already-idle session, and `endTransmit(reason:)`
records a stop reason only when something was actually transmitting. That
ordering is what keeps `.viewDisappeared` — an *unexpected* reason, which the
status panel shows to the operator — from turning every dropped link into an
accusation that the app lost its own screen. `SessionPaneStateTests` pins the
ordering, and pins the `onDisappear` line separately by hosting a bare
`PushToTalkButton` and removing it from the hierarchy: deleting that line fails
that test and nothing else, which was checked by deleting it.

### APP-19 — `Add channel` stops writing a blank channel ✅ DONE
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-21; reproduced
while driving.

A clean quit and relaunch — no interaction at all — came up with a third row in
the channel list: **"Unnamed channel", AllStarLink, no host**, selected, with the
connect form showing placeholder values. The two real channels were untouched.

This is almost certainly the source of the orphan rows the 2026-08-20 handoff
recorded as "four `allStarLink` channels with no name and no host, which cannot
be connected to… probably leftovers of an older run". They are not leftovers.
Something is minting them, and it appears to be launch itself.

**Not diagnosed.** The obvious suspects are the BU-9 draft path — `stashDraft()`
on `scenePhase != .active`, and the launch-time pruning of a draft belonging to
no channel that BU-9 resolved to keep — and whatever seeds `settings` when a
stored selection does not resolve. The reproduction is cheap, so start there
rather than from the code.

**Diagnosed 2026-08-21, and the title is wrong: launch does not invent
anything.** Measured, with the app not running, then launched and left alone:
three channels before, three after, and `selectedChannel` unchanged. Nothing on
the launch path can append — `RadioSession.init` reads the list and the drafts
and writes neither, and all three paths that reach `ChannelSet.add` are behind a
button:

* `connect()` adds the **validated** channel, which cannot be blank —
  `validated()` throws on a missing host or node.
* `saveDraft()` adds only when Save is pressed, and Save is disabled on a
  pristine form (`isDraftDirty` is false).
* `addChannel(_ channel: NodeSettings = NodeSettings())` — **the `+` button** —
  adds exactly the observed row: fresh UUID, `mode: allStarLink`, every string
  empty, `port: 4569`, and `ChannelSet.add` selects what it adds. It is the only
  fresh `NodeSettings` in the tree that ever reaches the list.

**Where the taps came from: the UI tests.** `ChannelLifecycleUITests`,
`ChannelDeleteAfterConnectUITests` and `M17EndOfOverUITests` all click
`Add channel` against the operator's **real** defaults, then name and delete what
they added. A run that dies between the click and the naming leaves precisely
this row behind — blank, `allStarLink`, selected — and the 2026-08-20 handoff
records four of them after five runs of which four died. That is the same
mechanism the delete test was already fixed for (it clears its own names first);
the blank row has no name to clear.

So what is left of APP-19 is not a launch bug. It is that **`+` commits an empty
channel to storage immediately, selects it, and nothing says it is unsaved** —
`isDraftAnUnsavedChannel` is false for it, because it *is* in the list — so a
single tap is permanent and only Delete removes it.

**That made the fix a design question rather than a bug fix**, and it was
answered the way BU-9's rule points: if a channel is a working copy and Save is
the only thing that writes one, then `+` hands over an unsaved draft and the row
appears when it is saved or connected — which is what `isDraftAnUnsavedChannel`
exists to describe. The alternative considered and not taken was to keep
committing on `+` and prune blank channels at launch, which is a rule about what
a stored channel may look like rather than about when one is stored.

**Two facts from the defaults, worth keeping either way:** the row is in
`au.charlesmartin.currawong.channels`, so whatever adds it also saves it; and
`channelDrafts` was `[]` at the time, so the BU-9 draft path is not holding it.

⚠️ **A correction to this entry as first written.** It said launch chooses the
invented row over the stored selection, on the evidence that setting
`selectedChannel` by hand and relaunching came up on the unnamed row anyway.
That was `cfprefsd` caching a `defaults write` made moments after the app had
been killed, not the app overriding anything: the hand-set selection was in force
on the following launches, and `ChannelSet.init` keeps a stored id whenever the
list still contains it, falling back to `channels.first` only when it does not.

**Done when:** launching with any stored channel list adds nothing to it; the
existing unnamed rows can be removed; and a test covers the launch path that
produced this.

✅ **Landed** in `currawong` PR #29, 2026-08-21 — and the first of those three
was already true, which is the finding. Launch adds nothing; `+` did.

`addChannel()` is `newChannel()` now and writes nothing: it points the form at a
new channel, and **Save or Connect is what puts it in the list**, which is BU-9's
rule with nothing carved out of it. Two consequences worth having written down:

* **A new channel typed into and neither saved nor connected does not survive a
  quit**, exactly as a reflector picked out of the directory does not. That is
  the trade BU-9 accepted for browsing, and the form says so on screen — "Not
  saved. Connecting will add this to your channels" — from the moment there is
  anything to lose.
* **The channel list's highlight follows the form**, not the stored selection.
  When the two differ no row is highlighted, which is the honest answer and also
  the feedback `+` needs: the row it used to create was the only sign it had done
  anything.

**The existing unnamed row is still the operator's to delete** — Delete works on
it, and nothing prunes blank channels at launch. A prune would be a rule about
what a stored channel may look like, which is a different decision from when one
gets stored, and nothing now creates them.

**Three UI tests moved with it, and two of them were lying.**
`ChannelLifecycleUITests` asserted on the *existence* of a row of its own name,
which a previous dead run had already left behind, and so reported "Delete did
nothing"; it also asserted `app.menus.count > 0` as "a context menu opened",
which is thirteen menu-bar menus, and then read `app.menus.firstMatch` — the
Apple menu. **It was green only because this machine's automation grant had
lapsed**, and failed the moment it could really right-click. Both it and
`M17EndOfOverUITests` now count rows, clear their own leftovers first, and scope
the menu query by its contents.

`M17EndOfOverUITests` deliberately does **not** press Save: the button is at the
bottom of the form, clicking it scrolls, and the fields typed into afterwards
then report frames outside the visible scroll area — so the clicks land on the
pane above and the field never takes focus. That reads like a broken text field
and is a scrolled one. Its connect is what adds the channel.

**Verified against the real app, not only in unit tests.**
`ChannelLifecycleUITests` passes on macOS — `+` writes nothing, Save adds the
row, Delete removes it — and it swept the leftover row a dead run had left in the
operator's list on the way through. On a branch carrying APP-18 as well,
`M17EndOfOverUITests` passed on air: connected to `m17-cbr.charlesmartin.au`
module A, keyed, unkeyed, disconnected, deleted its channel.

**The observer heard nothing during that automated run, and the hand-keyed over
that followed settles why.** Same app, same channel, same observer: keying the
PTT slab by hand produced `RX VK1CPM (stream 0x0745)` and `RX VK1CPM ended — end
of over`. So the transmit path is intact and the automated run's silence is the
microphone-grant case that test's own header documents — **an app launched by a
test runner cannot answer a TCC prompt, so every over it keys carries no frames
at all.** Worth knowing before anyone reads a silent `M17EndOfOverUITests` run as
a transmit fault: its app-side assertions are the half it can see, and the
observer is the other half only when a human has granted the microphone.

### APP-20 — Every pane gets the same column, and the sidebar its insets ✅ DONE
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-21, from
screenshots. ✅ **Landed** in PR #30.

Two spacing faults with one cause each, both of them a pane that had been left
out of a rule the other panes followed.

**The channel list's header sat flush against both edges of the macOS sidebar.**
The horizontal inset was applied at the *call site*, and only the tab layout
applied it — the split layout put `ChannelListView` in the sidebar bare. The rows
looked right either way, because a `List` insets its own rows; that is precisely
why the header, which is outside the `List`, did not. The view owns its insets
now. Padding the whole view instead would inset the rows *twice* and leave the
header hanging left of the names it labels.

**The Stations and Reflectors panes ran into both edges of the detail column,
with the Refresh button clipped off the right.** They were the only two panes
inserted into `detailContent` raw; the connect form, the keypad and the settings
screen all sit in a padded, width-capped `paneColumn()`. Unbounded, the reflector
rows' module chips — a dozen on a busy reflector, wrapped over three lines —
pushed the list wider than the column and took the header row with them. Both
panes use `paneColumn()` now, so the app has **one column width** rather than a
number chosen per pane, and the iOS directory tabs get it for the same reason.

Driven on both platforms rather than reasoned about. It also turned up **BU-12**,
which is in `BRINGUP.md` rather than here: on a short display the whole app was
taller than its window and macOS centred the overflow, which put the status panel
above the top edge with an empty channel list. **Fixed the same day** — a
`fixedSize` on wrapping text in the sidebar, which a `NavigationSplitView`
measures at an unspecified width — and the sidebar's *top* alignment, held back
for it, shipped with the fix.

### APP-21 — The view layer is tested on both platforms, and the UI tests stop editing the operator's app ✅ DONE
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-21, asking whether
the macOS-only UI testing was a compromise. It was, in two separable ways.
✅ **Landed** in PR #31.

**The hosted-view tests only ran on macOS**, and the case they cover is *iOS's*:
`PushToTalkButton`'s `onDisappear` release exists because leaving the Session tab
while keyed must unkey, and tabs are a compact-layout case. The one platform
covered was the one without the problem. `ViewHost` owns the difference —
`NSHostingView` in an off-screen `NSWindow`, or `UIHostingController` in a
`UIWindow` attached to the test host's scene — including the *never close the
window* rule that cost an afternoon under APP-18. The four pane tests now run in
`make test` as well as `make test-macos`, and deleting the `onDisappear` fails
the isolation test on **both**; checked by deleting it on both, so neither run is
vacuous. `ChannelListContextMenuTests` still reads an `NSMenu` and so stays
macOS-only in substance, but it no longer carries its own window.

**The UI tests wrote to the operator's real defaults**, which cost twice: a run
that died before its cleanup left a row behind, and the next run found two rows of
one name, deleted one, and reported that Delete did nothing — read as a live bug
for a morning under BU-9 and again under APP-19. The blank rows APP-19 was opened
for were made this way too. `DefaultsSuite` reads two launch arguments out of
`UserDefaults`' own argument domain, so only a launcher can set them, and it is
`#if DEBUG` so the hook cannot exist in a shipped binary. The **app** performs the
reset, not the runner, because on iOS a suite that is not an app group lives in the
app's container where the runner cannot reach it — one rule, both platforms. The
three mutating tests now assert they *started* from an empty list instead of
sweeping up after themselves, which makes a broken isolation visible rather than
silent.

One consequence has teeth: the on-air test's identity comes up empty now, and **a
test that transmits must not invent a callsign.** It reads the operator's own out
of the app's real defaults and fails with an explanation if there is none, rather
than putting a made-up callsign on a reflector. The delete test still types one
and says why that is safe there: it dials TEST-NET-1 and nothing leaves the
machine.

**Still a compromise, and named as one:** no XCUITest drives the *iOS* app.
`CurrawongOnAirUITests` is `supportedDestinations: [macOS]` and its 28 call sites
use `click()`, `rightClick()` and `typeKey(_:modifierFlags:)`, none of which exist
on iOS. Making it multiplatform means those behind `tap()`/`click()` helpers plus
the interactions that genuinely differ — swipe-to-delete versus a context menu,
and a SwiftUI `alert` being a *sheet* on macOS — and splitting the target so the
non-transmitting half can run in CI. Not done; the hosted-view layer was the
cheaper and more trustworthy half, and it is the one that catches APP-18-class
faults.

### APP-22 — `Add channel` puts a row in the list, provisionally ✅ DONE
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-21. ✅ **Landed**
in PR #33.

APP-19 stopped `+` writing a blank channel to storage, which was right about
storage and left the button with no visible effect: the row it used to create was
the only feedback it had.

So the draft appears in the list, at the bottom, marked **Not saved**, and **Save
or Connect is still the only thing that stores it.** Quit without either and it is
gone, exactly as a reflector picked out of the directory is, so nothing can leave
a permanent hostless row behind.

**The maintainer chose this over two alternatives**, and the rejected ones are
worth keeping: saving the row immediately is the fault APP-19 was opened for (one
stray tap, a hostless row only Delete removes), and saving it but pruning blank
rows at launch means the app silently deleting a stored channel, including one
half-filled on purpose.

A browsed reflector gets the same row, because it is the same state — the form
pointed somewhere that is not in the list — which makes it a rule rather than a
special case for one button. Three details: the row says **"New channel"** rather
than "Unnamed channel", which is the wording the connect form's own placeholder
already uses and reads as an invitation rather than a fault; the row is outside
the `ForEach`, because `onDelete` and `onMove` work in offsets into the *stored*
array; and its menu offers **Discard**, not Delete, because there is nothing
stored to delete — `discardDraftChannel()` refuses when the draft *is* a stored
channel, so it cannot become a second, quieter way of losing one.

### APP-23 — the channel flow: nothing moves, a channel is one tap, and one Connect ✅ DONE
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-22, after the
BU-16/BU-17 session. Four complaints, filed as one task because each is part of
the same journey — *choose a channel, connect, talk* — and fixing any one alone
leaves that journey stranger than it is now.

**1. The transmit banner must not move the UI.** `TransmitBanner` is inserted
above the pane container when transmit begins, so keying pushes everything down
— including the PTT button under the operator's finger. Colour and wording
carrying the state is right; motion is not. The slot becomes **permanent**: one
strip that is always in the hierarchy and changes only its colour and its text.
SF-4's structural guarantee is untouched, because what makes the banner
unhideable is that it is a sibling of the `TabView`/`NavigationSplitView`, not
that it comes and goes.

**2. A channel can be switched while connected.** The list greys out with
"Disconnect to switch, add or delete channels." The backstop it explains is real
— `select(_:)` refuses unless disconnected, because a destination changing under
a live call would leave the screen describing one node while the audio came from
another. But *tap another channel to go there* is what a radio does, and making
the operator disconnect, choose, then connect is three steps for one intent. So
the gesture is answered rather than refused: choosing a channel while connected
**hangs up, selects, and dials the new one**, as one sequence owned by
`RootView` beside the connect sequence it already owns. The invariant holds at
every frame, because the selection still only changes while disconnected. Add,
edit and delete stay locked while connected — those are not "go there now".

**3. One Connect button, not two.** There is one under the PTT slab
(`SessionLinkButton`) and one at the foot of the connect form. The form's goes.
`SessionLinkControl`'s own note already argues the case from the other side: the
session pane's button exists because that is the screen an operator watches
while talking. And since APP-16 the status panel names the destination, so the
session button is not a blind second entry point. The form keeps **Save**, which
is the thing only it can do.

**4. iOS: the channel list gets the screen, and choosing takes you to the
radio.** The Channels tab currently splits into a list capped at 320 points and
a connect form under it, so the list is squished when it is the most important
thing and the form is cramped when it is needed. With the form's Connect gone
(3) the split has less to justify it. The list takes the tab, and the channel
details move behind navigation — a push from the row, which is the iPhone idiom
for list-then-detail. **Selecting a channel goes to the Session tab**, which is
the pattern the Stations and Reflectors tabs already use (`onChosen:`, today
pointing at `.channels`; it points at `.session`). A left popover was considered
and not taken: that is what the split layout already is on iPad and Mac, and on
iPhone it is a non-idiom that would need building.

**Not in scope:** the split layout's arrangement (Mac and iPad are the case that
works), and anything about what a channel *is* — APP-19 and APP-22 settled that
and this task changes no storage rule.

**What landed.** `RadioSession.switchChannel(to:)` is the sequence for (2): it
hangs up, selects, and answers whether the caller should dial, with `RootView`
placing the call so the EchoLink proxy is sourced the one way it already is.
`select(_:)`'s refusal is untouched, and the tests that pin it still pass — the
sequence reaches the new channel legally rather than by relaxing the invariant.
The link state is preserved rather than forced: tapping a row while connected
moves the call, tapping one while disconnected only selects, because a single tap
in a list must not key a transmitter.

Two things worth knowing for the next reader:

* **The strip is drawn without an `NSView` of its own**, so on macOS the pane
  container is still the only child AppKit is handed — inset 55 points from the
  top. `WindowSizingTests` asserted on that child's *height*, which silently
  became "55 short of the window" once the strip was permanent. The assertions
  are about where the region **ends** now, which answers the same question in
  both layouts. BU-12's canary is untouched.
* **The ⓘ is disabled while a link is up, and the row is not.** The details form
  edits the draft, the draft follows the selection, and selecting is refused
  mid-call — so an enabled ⓘ would open the form on somewhere other than the row
  that was tapped. The row has no such problem, because going somewhere includes
  hanging up.

Verified with 680 tests on macOS and an iOS device build. **The iPhone layout has
not been driven by hand** — no XCUITest reaches iOS (see APP-21) and this
machine's automation grant has lapsed, so the push, the ⓘ and the jump to the
Session tab are covered by the hosted-view and view-model tests rather than by a
run on the phone.
### APP-24 — the audio policy follows the route, so a cold over stops existing
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-23, while
`BU-15` was being fixed — and it is their idea, recorded in their words: *"in
the olden days when I coded up iOS apps using my own brain and hands, I was
totally comfortable having a music app in `.playAndRecord` from launch. So
opening after connect doesn't seem wrong."*

`BU-15` is fixed: one press, one key-down, on iOS and macOS, with and without an
accessory. What it costs is **~1.0–1.2 s from press to carrier on a cold over**,
because everything that moves the route now happens before anything is keyed and
the route has to be waited out. A warm over — one inside the 3 s hand-back
linger — costs **23 ms**, measured.

**So the fix is not a shorter wait. It is to stop making overs cold.** The
per-over hand-back exists for `BU-14`, which is a *Bluetooth* problem: the Q2L
mutes its own BLE PTT notifications while its Classic side sits in an idle HFP
call, so the session must drop back to `.listening` between overs to keep the
button alive. **With no Bluetooth device in the route there is nothing to hand
back** — no HFP to pin, no LED, no muted button — so the session could hold
`.radio` and keep its engine, and a cold over would stop existing.

That is the configuration the maintainer says they will mostly be running
(2026-08-23): *"mostly I'll just run currawong on iOS and macOS with normal
audio hardware."* It is also the configuration every operator without a
Bluetooth PTT accessory is in.

**The shape.** `AudioSessionPolicy` selection becomes conditional on whether a
Bluetooth device is in the current route, rather than unconditional:

| route at connect | policy between overs | first PTT |
|---|---|---|
| speaker, wired, receiver | `.radio`, held from connect | instant, no wait, no dance |
| Bluetooth (Q2L, AirPods, car) | `.listening`, as now — `BU-14` requires it | ~1.0 s, as now |

Bluetooth arriving or leaving mid-QSO is itself a route change while idle, which
the app already observes (`RadioSession.onIdleAudioRouteChange`), so the policy
can follow the route rather than being decided once at connect.

**Two things to verify on a device before believing the table**, both raised when
this was costed and neither measured yet:

* That a held `.radio` on a speaker route does **not** light the recording
  indicator. It should not — that follows the microphone tap, not the category —
  but it is the one outcome that would make this unshippable, because an app
  showing a live-microphone dot while merely connected is exactly the impression
  this app must never give.
* That `.voiceChat` mode is not quietly degrading receive audio on the speaker
  for the whole QSO. If it is, the held policy wants `.playAndRecord` without
  `.voiceChat` while idle, and only the full `.radio` policy while capturing.

**Related, and possibly the same change:** `BU-18`. macOS holds HFP for the whole
session after the first over — measured 69 s, across overs and idle — because
`discardsEngineOnHandback` is false there, so the engine keeps its input unit and
CoreAudio keeps the route. Both items are about what the app holds between overs;
whoever takes one should read the other.

**Closed when** a cold over on a non-Bluetooth route keys the carrier in the same
tens of milliseconds a warm one does, `BU15FirstOverUITests` still passes with the
Q2L attached, and the two verifications above are recorded rather than assumed.

### APP-25 — a TestFlight build somebody outside can install
**Where:** `currawong`. **Raised by:** the maintainer, 2026-08-23: *"I'll also
want to get to the point where I can setup the testflight entry in appstore
connect in case someone wants to see a beta."*

**The plumbing works**: a merge to `main` builds in Xcode Cloud and the iOS and macOS
builds upload and are accepted (2026-09-04). Deliberately scoped as the
plumbing only — the question was whether an archive can be built, uploaded and
installed at all, not whether the app is finished. Brought up to date
2026-11-14 for release 0.4.0, after `APP-41` to `APP-44`.

**What exists already:** the bundle identifier (`au.charlesmartin.currawong`),
the team (`DEVELOPMENT_TEAM: EDH387FRHA`, `CODE_SIGN_STYLE: Automatic`), a
version and build number (`CFBundleShortVersionString`, `CFBundleVersion: 1`),
the usage descriptions the two prompts need (`NSMicrophoneUsageDescription`,
`NSLocalNetworkUsageDescription` — the Bluetooth one went with `APP-41`), and
an entitlements file. All in `project.yml`, which is where they must be changed —
the `.xcodeproj` and `Info.plist` are generated.

**What is missing, in the order it will bite:**

1. ✅ **An App Store Connect record** for the identifier. Created 2026-08-23,
   against an explicit App ID registered in the portal — the New App form's
   bundle-ID picker lists only explicit identifiers, so that registration has
   to come first. `au.charlesmartin.currawong.liveactivity` needs an identifier
   too, but nothing waits on it: it never appears in that picker and automatic
   signing registers it on the first archive. It gets no record of its own.
2. ✅ **`CFBundleVersion` has to move per upload.** App Store Connect refuses a
   build number it has already accepted, and `"1"` is hard-coded in
   `project.yml` for both the app and the extension — which must move
   *together*, or the upload is rejected rather than the build. Handled by
   `ci_scripts/ci_post_clone.sh` from Xcode Cloud's `CI_BUILD_NUMBER`, which is
   better than the `make` target imagined here because nothing has to be
   remembered. `CFBundleShortVersionString` is untouched: that one is a
   release decision and belongs in a commit.
3. ✅ **The `CurrawongOnAir` scheme must not ship.** It transmits on air, under
   a callsign from the environment, against live reflectors. Settled by
   selection: the cloud workflow archives the `Currawong` scheme, whose only
   test target is `CurrawongTests`, and the on-air and screenshot targets are
   in schemes of their own (`project.yml`).
4. ✅ **Export compliance.** `ITSAppUsesNonExemptEncryption: false`, declared in
   `project.yml` rather than answered on a web form each upload. `false` is the
   true answer and was checked rather than assumed: no cipher is implemented
   anywhere in either tree. M17's TYPE encryption bits are *read* only, so an
   encrypted stream is refused instead of played as noise (`FR-2.5`,
   `M17ReflectorProtocol.Playability`); the IAX2 and EchoLink MD5
   challenge-response is authentication; the portal login rides the OS's TLS.
   All exempt. Revisit the day any of that stops being true.
5. **App privacy answers**: ✅ drafted 2026-09-04, below. **Nothing collected,
   nothing tracked, no analytics** — answered as *Data Not Collected*, and
   checked against the tree rather than assumed.
6. **`UIBackgroundModes`** will draw a review question. ✅ drafted 2026-09-04,
   below. One mode, `audio`, since `APP-41`.
7. **Beta test information**: ✅ drafted 2026-09-04, below.

#### Item 5 — the privacy answers, written once

The App Store Connect answer is **Data Not Collected**, every category. What
makes that true, and the two things that look like exceptions and are not:

- **No analytics, no tracking, no advertising identifier, no crash reporter.**
  There is nothing to configure off, because there is no SDK to configure: the
  app has no third-party dependencies at all, and the library's one is
  `swift-argument-parser`, which is not in the app's build. `AppTrackingTransparency`
  is not linked, so no tracking prompt is wanted and none should be offered.
- **What the app stores, it stores on the device.** The channel list, the
  operator identity (`OperatorIdentity` — callsign, name, location, all typed by
  the operator) live in `UserDefaults`; the node and
  EchoLink secrets live in the Keychain. None of it is uploaded, and there is
  no account with us to upload it to. On macOS these now live in the app's
  sandbox container (`APP-32`).
- ⚠️ **Do not write "no account required" anywhere** — not in the App Store
  description, not in the TestFlight brief, not in the README. It is true of
  Currawong and false of getting on the air, and it laminates a privacy fact
  onto a licensing one. **Two separate statements**, which is APP-33's rule:

  > Currawong has no accounts and no server of its own — nothing you type
  > reaches us.

  > Currawong does not verify licences. Amateur transmission requires a licence
  > in your country; your callsign is sent with every transmission and
  > identifies you as responsible for it.

  The first is the privacy claim and belongs in this item. The second is a
  disclosure, it is what the operator acknowledges in the app (APP-33), and the
  App Store copy should say the same thing the app says.
- **The microphone is the app's function, not collection.** Voice goes to the
  node or reflector the *operator* dialled, over the air to whoever is
  listening, along with the callsign every mode carries — which is a legal
  requirement, not telemetry. It does not reach us, and there is no server of
  ours in the path. If a reviewer reads "audio data" as collection, this is the
  distinction to draw: the destination is the operator's choice and the
  transmission is the point of the app.
- **Four outbound HTTPS fetches, all to third parties the operator is already a
  user of**, and worth having listed before the form asks:
  `m17-project.github.io` (the M17 host file), `stats.allstarlink.org` (node
  info, node number in the URL and nothing else),
  `www.echolink.org/proxyFind.jsp` (the public proxy list, in `EchoLinkKit`) and
  `api.allstarlink.org/v1/appauth/request` (a token for each call made with an
  AllStarLink account, in `IAX2Kit`). The first two use `URLSessionConfiguration.ephemeral` — no cookie
  jar, no persistent cache, no identifier that outlives the fetch. The last one
  sends the operator's own AllStarLink credentials to AllStarLink, which is what
  logging in to a service means; it is still not data collected by us.
- **No location.** `CoreLocation` is not linked and there is no location usage
  string. `OperatorIdentity.location` is a free-text field the operator types,
  and the proxy list's "distance" is computed from the *published* proxy
  entries, not from the device.

#### Item 6 — the background modes answer

**One mode is declared since `APP-41`**, `audio`; the `bluetooth-central`
paragraph below is kept for the day the accessory input returns. The reasoning
is in `project.yml` beside the declaration:

- **`audio`** — `PD-2`'s answer, and the one this item was opened for: it is
  what keeps a *received* signal alive with the screen locked. A repeater does
  not stop talking because the phone did, and an app that goes deaf on lock is
  not usable as a radio.
- **`bluetooth-central`** (not declared since `APP-41`) — the PTT accessory's
  BLE link, which must stay up with the app backgrounded or the physical button
  stops keying. This is not hypothetical: ~25 accessory press/release pairs were delivered to a
  backgrounded Currawong on 2026-08-22, logged edge by edge (`BU-10`).

`PD-4` (no CallKit) and `PD-3` (no multicast entitlement) are the two things a
reviewer might otherwise expect of a VoIP-shaped app and which this app
deliberately does not do — and `voip` is deliberately **not** in the list, which
is the same decision seen from the other side. If asked why a voice app has no
CallKit: it is an amateur-radio half-duplex link, not a telephone call, and
CallKit's semantics and regional restrictions are wrong for it.

#### Item 7 — the beta brief

The text testers see is `TestFlight/WhatToTest.en-US.txt` and the Beta App
Description in `docs/APP-STORE.md`; this is the draft they came from. Short,
because `BRINGUP.md` says what is honest:

> Currawong connects an iPhone, iPad or Mac to an amateur-radio node or
> reflector — AllStarLink, EchoLink or M17. **You need your own licence and
> callsign to transmit**, and credentials for whichever network you use.
>
> What to look at: give your callsign, add a channel (pick the network, then a
> reflector, a station or a node), connect, hold the PTT button, and check that
> the status strip agrees with what you actually hear. Tell me when it does not.
>
> Known and not worth reporting: the on-screen button is the only way to
> transmit, so there is no Bluetooth or headset button; a Bluetooth headset
> used for audio may stop carrying it after keying (`BU-13`); the first
> transmit after a pause takes about a second to key (`APP-24`).

**The one thing to say out loud in that brief**: an accidental open microphone
into a repeater is the failure this app is built to prevent, so a stuck transmit
is the highest-value thing a tester can report. The watchdog (`SF-1`) will
end it; that it *had* to is the bug.

**The route: Xcode Cloud.** Chosen 2026-08-23 over
the `xcrun altool` path this task first assumed, so that signing is Apple's
problem rather than a set of certificates in CI secrets.

The obstacle is that Xcode Cloud clones the repository and expects to open a
project, and there is none — `*.xcodeproj` is generated and gitignored.
`ci_scripts/ci_post_clone.sh` covers it: Apple runs that hook after the clone
and before dependency resolution, which is early enough to install xcodegen and
generate the project. One consequence of that ordering is written into the
script and is easy to forget:

- **No `Package.resolved` exists yet, and Xcode Cloud will not compute
  one.** It resolves with automatic resolution disabled, so a clone with no
  resolved file fails at *Resolve package dependencies* with "a resolved file
  is required when automatic dependency resolution is disabled" — the first
  cloud build failed exactly there, 2026-08-23. The file belongs inside the
  generated `.xcodeproj`, which is never committed, so the pin is committed as
  `ci_scripts/Package.resolved` and the post-clone script copies it into
  `Currawong.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/` after
  generating. That pin, not `project.yml`'s `from:`, is what the cloud build
  builds; `make resolved` refreshes it and it belongs in the same commit as any
  package change, because a stale pin fails the same way a missing one does.
- ~~**The framework is rebuilt on every cloud build**, roughly four minutes.~~
  **Gone with APP-31**, which removed `Codec2.xcframework` from the app
  entirely. Every cloud build is four minutes shorter and needs no cmake.

Configuring the workflow needs a **locally** generated project, because the
setup wizard reads the scheme list off disk. Run `make generate` first. What
the wizard stores is only the project and scheme names, both of which the
post-clone script reproduces. The scheme is `Currawong`; both it and
`CurrawongOnAir` are generated into `xcshareddata`, so item 3 above is settled
by *selecting* the right one.

**Every merge to `main` builds**, documentation-only ones included: the
`Build releases` workflow's iOS and macOS archives appear as `xcode-cloud`
checks on the merge commit. The start conditions live in App Store Connect, so
those checks are what a session without access to it can read.

**Who receives a build is also set there, not here.** The workflow needs one
*TestFlight Internal Testing* post-action per platform, each naming the
internal group. They were configured on 2027-01-01, so a build on `main` is meant
to reach internal testers with no further step; the first one to arrive is the
proof. Nothing in this repository can add or confirm them. What the repository does supply is the notes: Xcode Cloud reads
`TestFlight/WhatToTest.<locale>.txt`, from a `TestFlight` directory beside the
`.xcodeproj`, and attaches it to the build as *What to Test*.

**Two things this route does not cover:**

- **macOS — but less of it than this said.** **The Mac build uploads and is
  accepted, 2026-09-04**, alongside iOS; `APP-32`'s sandbox entitlement closed
  ITMS-90296 and the cloud has now shown it. So Mac TestFlight is a route that
  works today, not one that would work if wanted. What Xcode Cloud still does
  not cover is `PD-5`'s *other* half: Developer ID plus notarisation, for a Mac
  build distributed outside the App Store. **That is `APP-40`**, a local script
  rather than a CI job, and it is a distribution channel rather than a blocker.
- **The terminal-first rule.** Xcode Cloud workflows are configured in Xcode or
  App Store Connect and have no terminal equivalent, which is a real exception
  to the rule in `CLAUDE.md` and is taken deliberately. Everything that *can*
  live in the repository does: the post-clone script is an ordinary shell
  script and runs by hand.

**Not in scope:** anything about whether the app is *ready*. `BU-7`, `BU-10` and
`BU-18` are all open, and a beta build with known open faults is fine so long as
the tester is told which.

### APP-31 — remove Codec2 from the build

✅ **DONE**, 2026-08-29. The maintainer's call: Weebill works, so the app stops
carrying a second Codec 2.

Deleted `Codec2.xcframework` and everything that existed to produce or consume
it — `Sources/Currawong/Codec2Codec.swift`, its tests,
`scripts/build-codec2-xcframework.sh`, `make codec2` and the framework
prerequisite on `generate`, the cmake install and framework build in
`ci_scripts/ci_post_clone.sh`, and the unreachable
`M17LinkError.codecUnavailable`. `M17CodecIntegrationTests` is kept and now
runs against `CompositionRoot.makeVoiceCodec()` rather than a named type, so it
tracks whatever the app actually injects.

What this buys, beyond a smaller build:

- **The app ships no LGPL code.** `LP-4` constrained the app only through that
  framework and now has nothing here to bind, and **`OQ-6` is avoidable rather
  than answered** — the LGPL §6 relinking question was about shipping an LGPL
  library inside a signed iOS app, and the app no longer does. Both are the
  library's requirements; amending either is a change to
  `swift-hamvoip/docs/DESIGN-REQUIREMENTS.md` and is **not** done by this task.
- **A fresh clone builds with xcodegen and Xcode alone** — no cmake, no four
  minutes.
- **Every Xcode Cloud build is four minutes shorter**, which matters because
  that build was uncacheable.
- **One fewer embedded, separately signed binary** to satisfy under App
  Sandbox, which was the next piece of work here and is now `APP-32`.

`FR-2.4` is untouched: an M17 stream frame still carries Codec 2 3200, and
`M17Kit.WeebillVoiceCodec` (M17-7) is what encodes it since APP-27.

**Reversing this is a real decision, not a revert.** See `docs/CODEC2.md`,
which is now the record of what was removed and why.

### APP-32 — App Sandbox on the macOS build

✅ **DONE**, 2026-08-29. The macOS archive uploaded and was rejected;
this is the fix.

**Raised by:** Xcode Cloud build 6 (macOS, 2026-08-23), whose archive and export
were both clean and whose *upload* App Store Connect refused:

> **ITMS-90296: App sandbox not enabled** — The following executables must
> include the 'com.apple.security.app-sandbox' entitlement with a Boolean value
> of true.

That is unconditional for TestFlight and the Mac App Store. iOS passed the same
build, which is the signature of the fault rather than a coincidence: iOS has no
App Sandbox entitlement at all, because every iOS app is sandboxed already. One
multiplatform target with one entitlements file cannot answer both platforms, so
the file was split.

**What changed:**

- `Sources/Currawong/Currawong-macOS.entitlements` is new — App Sandbox plus the
  three capabilities the app actually uses: `network.client` (the UDP to nodes,
  reflectors and the EchoLink proxy, and the two outbound HTTPS fetches in
  `M17HostFile` and `NodeLookup`), `device.audio-input`, `device.bluetooth`. The
  Keychain access group carries over unchanged.
- `project.yml` selects it with `CODE_SIGN_ENTITLEMENTS[sdk=macosx*]`,
  conditioned on the SDK the same way `LD_RUNPATH_SEARCH_PATHS` above it
  already is. `Sources/Currawong/Currawong.entitlements` keeps the iOS build and
  its "no App Sandbox" paragraph was rewritten rather than deleted — the
  reasoning it recorded is still true of iOS.

**What was deliberately not granted:**

- **No `com.apple.security.network.server`.** Nothing listens. Neither the app
  nor the library constructs an `NWListener`, and the datagram transport
  receives on the connection it dialled, which the client entitlement covers.
- **No multicast entitlement.** `PD-3` is untouched and not weakened:
  `com.apple.developer.networking.multicast` is a separate, Apple-approved
  entitlement and is not requested. `NSLocalNetworkUsageDescription` is a usage
  string and is unrelated to both.
- **No file-access entitlements.** The app opens no documents — no
  `fileImporter`, no `NSOpenPanel` — so there is nothing to grant.

**Verified here:** `make test-macos` green; the Release macOS build's signature
carries exactly `app-sandbox`, `network.client`, `device.audio-input`,
`device.bluetooth` and the Keychain group and nothing else (Debug additionally
shows Xcode's own test-harness temporary exceptions, which do not ship); the iOS
build's signature is unchanged, with no sandbox key; and the sandboxed Release
build launches, runs in a container and logs no sandbox denial.

**The on-air check is done, 2026-08-29**, which is what the workspace note
asked for and what a build cannot show. Against node 44309 and M17-CBR, on the
sandboxed Release build, all three capabilities were exercised by the operator:
the connect completed to both services (`network.client`), the Q2L keyed PTT
over BLE (`device.bluetooth`), and capture ran (`device.audio-input`). **No
sandbox denial was logged for the app at any point.**

**And the cloud confirms it, 2026-09-04.** Xcode Cloud is green on both
platforms and both were *accepted by App Store Connect* — which is the step that
matters, because ITMS-90296 was an upload rejection and an archive that builds
and exports cleanly is exactly what build 6 already did before being refused.
The entitlement is therefore right in a cloud-signed archive and not only in a
locally signed one, which is the check the list above could not make.

**The session did find a fault, and it is not this one.** Switching the audio
device mid-session and keying leaves the app permanently unresponsive: an
Objective-C exception from `installTap` unwinds through a `defer`-released
`NSLock` in `RadioCore.AudioPipeline` and orphans it. It is **`BU-25`**, it is
`BU-24`'s exception still reachable with RC-15 in place, and the fix was a
library task in `swift-hamvoip` — **RC-16, since released as v0.8.0 and pinned
here; `BU-25` is closed.** It reproduces identically on an un-sandboxed
build of this same commit — a control built by swapping only
`CODE_SIGN_ENTITLEMENTS` back — so **APP-32 neither causes nor worsens it**, and
that control is the evidence rather than the argument.

**One behaviour change to expect, which is not a bug:** a sandboxed build is a
different defaults and Keychain client from an un-sandboxed one. macOS relocates
its preferences into the app's container, so **an existing local macOS install's
channel list and stored secret will not appear** in a sandboxed build. It
presents as an empty channel list and a re-prompt for the secret. There is no
migration and none is planned; the Mac build has never been distributed to
anyone, so the only affected install is the maintainer's own.

## Phase 5 — BLE PTT (after APP-2)

✅ **DELIVERED — but in the app, under APP-5, not as BLE-1 … BLE-3.** The three
rows below were written before the app existed and describe work that has since
shipped as one input layer, because `RadioSession` conforms to `PTTSink` and
all three inputs share one release path. They are kept for their requirement
citations and their "no whitelist" instruction, both of which the
implementation honours. **Do not open a `task/ble-1` branch expecting to find
this work undone** — read APP-5, then `BRINGUP.md` for the part
that genuinely remains, which is that none of it has met a real accessory.

- **BLE-1** — `BLEPTTManager` (CoreBluetooth, `bluetooth-central`
  background mode): scan, connect, auto-reconnect; connection loss while
  transmitting forces `stopTransmit` (SF-2). Wrap CoreBluetooth behind a
  protocol so the state logic is unit-testable with a fake central.
- **BLE-2** — **Learn mode (PT-3):** subscribe to all notifying
  characteristics of a chosen accessory; record which
  (service, characteristic, payload) pairs fire on press vs release; persist
  as a mapping. No device whitelist anywhere.
- **BLE-3** — Runtime: apply learned mapping → press/release edges drive
  PTT; UI indicator for accessory link state.

### APP-33 — the first-transmit licence acknowledgement
**Where:** `currawong`. **Raised by:** the maintainer, 2026-09-22, reviewing how
the app handles login and setup: *"it seems poor form to say 'no account
required' — the account is a licence that we don't check."*

**The question that started it.** A ham app normally opens with a setup flow:
licence check, callsign, registration. Currawong has none, and the maintainer's
instinct was that the absence was being *marketed* rather than disclosed.

**What was established first, and it corrects an earlier reading in this
conversation.** All three networks the app can reach — AllStarLink, EchoLink and
M17 — check a licence when they issue the account or token that gets an operator
on the air. An earlier draft of this reasoning had M17 as the odd one out, on
the grounds that its reflectors are unauthenticated (`FR-2.3`; the connect form
already says *"M17 reflectors are unauthenticated. Your callsign identifies
you."*). That framing was wrong: the reflector is not where an M17 operator is
vetted, and the app was never patching a hole. **So this task is not a
mitigation.** It states an obligation the operator already carries, at the one
moment it becomes real, in an app that can otherwise be installed by anybody.

**What it is not, and must not become.** A licence check. There is no global
register; national registers are inconsistent and some are not public, so a
check would work for VK, US and UK operators and quietly exclude everybody else.
It would also mean sending a callsign to a third party, which the app otherwise
does only to networks the operator is themselves a user of (`APP-25` item 5).

**Delivered.**

1. **`LicenceAcknowledgement`** (`Sources/Currawong/LicenceAcknowledgement.swift`)
   — the stored version, the wording, and the sheet. A **version integer, not a
   `Bool`**, so materially changed wording can be put in front of an operator
   again; deliberately not keyed to the callsign, since a contest call is a
   legitimate reason to change it and re-asking would train the operator to
   dismiss it.
2. **One gate, in `RadioSession.beginTransmit(from:)`** — the single choke point
   every PTT source funnels through. Placed **after** the connected guard (a
   licence notice shown to somebody who is not connected is noise) and **before**
   all the hold bookkeeping, so a refused press costs one boolean and no
   `await`: it cannot perturb the `BU-15`/`BU-16` key-down ordering. Not
   branched on `PTTSource` — a fob press raises the same sheet, which then
   *waits*, so an operator whose phone was in their pocket finds out why nothing
   happened rather than being told nothing at all. Either way the radio stays
   unkeyed.
3. **Accepting does not transmit.** The press that raised the sheet is spent.
   Keying a radio as a side effect of dismissing a dialogue is the
   stuck-microphone shape this app exists to prevent.
4. **Declining stores nothing** and leaves a working, listening radio. `Listen
   only`, not `Cancel`: it is a supported way to use the app.

**The RF wording, which is the half the maintainer specified.** *"Some of the
nodes and reflectors you can reach from here are linked to radio transmitters
and some are not. Currawong cannot tell which — assume anything you send may go
out over the air."* General rather than per destination, because the app
genuinely cannot tell: the M17 host file does not say, and an EchoLink
conference may be bridged to a repeater at the far end without anything in the
protocol mentioning it. A wrong guess in the reassuring direction is the one
that matters.

**What gating transmit rather than launch does and does not buy.** An operator
may install, connect and listen without ever seeing the sheet — nothing in
`connect()`, the browsers or the receive path consults it. But the three
networks all require an identity on the wire to connect at all, so the
unlicensed listener this permits is a case *Currawong* allows and the networks
mostly do not. The gate is honest about the app's own behaviour; it does not
claim to have opened a door somebody else keeps shut.

**The on-air target needed a hook.** `CurrawongOnAirUITests` wipes its defaults
suite at every launch, so without one every on-air test would spend its **first
press** raising and dismissing a sheet — and that press is what `BU-15`
measures. `DefaultsSuite.acknowledgeLicenceArgument` starts a run already
acknowledged: `#if DEBUG` only, like the other two launch arguments, and it
writes only inside the custom-suite branch, so no argument combination can
pre-acknowledge the operator's own defaults. The gate itself is tested properly
in `LicenceAcknowledgementTests`, from every `PTTSource`.

ℹ️ **`m17-cbr.charlesmartin.au` is not RF-linked**, which is why the on-air
target may key it repeatedly without putting a test pattern over anybody's
repeater. Now recorded in both on-air test files rather than left as something
one person happens to know — and it is the concrete case behind the wording
above: one of the reflectors that is *not* linked, which the app cannot
distinguish from one that is.

**Also under this task:** `APP-25` item 5 gains the rule against writing "no
account required", with the two statements that replace it.


### APP-34 — take library v0.8.1, so the app builds under Xcode 27 ✅ DONE 2026-09-23
**Where:** `currawong`. **Needs:** swift-hamvoip `EL-16`, released as `v0.8.1`.

Found on 2026-09-23, when `make build` on `107eaea` failed before compiling any
app code:

```
error: The package product 'EchoLinkKit-product' cannot be used as a dependency
of this target because it uses unsafe build flags.
```

The library's `CGSM` target (vendored libgsm, EL-8) carried `unsafeFlags(["-w"])`
in every release from `v0.3.0` to `v0.8.0`. SwiftPM refuses `unsafeFlags` in a
dependency resolved by version, which is how `project.yml` names the library.
This project built against those tags until Xcode 27.0 was installed on
2026-09-15. Nobody rebuilt under an older Xcode afterwards to confirm the
upgrade is the cause, but nothing else changed. The library's EL-16 removed the
flag. **Xcode Cloud hits the same error** as soon as it builds with Xcode 27,
whether or not a local build has been tried.

The fix is only the floor bump plus `make resolved`: there is no API change, so
no code changes with it. The floor is `from: 0.8.1`, resolved and pinned at
`260a505`.

**Done when:** a fresh `make generate` resolves `0.8.1`, and the device build and
both test destinations pass under Xcode 27.0. ✅ All three: 731 simulator tests
and 737 macOS tests, 1 skipped each, as before. Before the tag existed, the app
code at `107eaea` had already passed both suites against `v0.8.0` through a local
path dependency, which the check does not apply to. So the version-resolved
build is the only new thing tested here.


### APP-35 — a comment pass over `Sources/` ✅ DONE 2026-09-23
**Where:** `currawong`. **Needs:** nothing.

On 2026-09-23, 47% of the non-blank lines in `Sources/` were comments (7,818
comment lines to 8,656 of code). Much of that was history: 485
comment lines cited a task or fault ID, 145 used history wording ("used to", "no
longer", "on air") and 33 carried a date. At least one claim was false. The
`CompositionRoot` header said `NetworkClient` had no event stream, no received
audio and no way in for captured audio, but the library has had all three since
`v0.3.0` (RC-10).

The rule is in `CLAUDE.md` under "Comments". `scripts/comment-only-diff.py`
checks that a pass changes nothing but comments.

Three examples went first, to calibrate the density: `RootView.detailColumn`,
the `CompositionRoot` header, and `RadioSession.newChannel`. The rest goes one
area at a time, in PRs containing only comment changes.

**Not in this task:** code changes the pass turns up. The first is that the
link factories in `CompositionRoot` map each client's concrete `events` rather
than `NetworkClient.radioEvents`, which may make much of ``RadioLinkEvent``
redundant. That is a design question and gets its own task.

**Done when:** `Sources/` is at or under roughly 30% comment lines, no comment
retells history, and every PR in the pass passes the comment-only check.

**Done 2026-09-23: 47% to 27%** (7,818 comment lines to 3,218, code
unchanged). Two passes, one commit per area per pass. The pass also fixed
about twenty comments that were false or attached to the wrong declaration,
rather than merely long. Examples: M17 described as never validated on air,
sandbox and permission claims contradicted by APP-32, and unsaved drafts
said to survive a quit.

Code issues it found, for a separate task:

- `RadioSession.lastTransmitEndedAt` is written and never read. It served the
  withdrawn `repairQuietPeriodAfterTransmit`, which is also dead code.
- `BLEPTTController.lastRepairAt` is written and never read.
- `RootView.connectTitle` is declared and never used.
- The three link factories in `CompositionRoot` repeat the same event pump,
  frame relay and `close` block almost line for line.
- The link factories map each client's `events` rather than `radioEvents`
  (above).


### APP-36 — remove the unused code APP-35 found ✅ DONE 2026-09-23
**Where:** `currawong`. **Needs:** APP-35.

APP-35 found four declarations with no reader. APP-36 removes them, plus the test
scaffolding that existed only to feed one of them:

- `RadioSession.repairQuietPeriodAfterTransmit`, a deprecated constant withdrawn
  under BU-14. Its "do not reinstate" warning is now one comment in
  `isIdleForAccessoryRepair`. That comment points at
  `testARouteChangeJustAfterAnOverDoesAskForARepair`, the test that actually
  holds the rule.
- `RadioSession.lastTransmitEndedAt`, which only that quiet period read.
- `BLEPTTController.lastRepairAt`, together with the injected `now` clock that
  only it used, and `BLEPTTControllerTests.TestClock`, which no test ever
  advanced.
- `RootView.connectTitle`.

No behaviour changes: nothing read any of these.

**Done when:** none of the four names appears in `Sources/` or `Tests/`, and the
device build and both test destinations pass.


### APP-37 — one link assembler, and keep the app's own event wording ✅ DONE 2026-09-23
**Where:** `currawong`. **Needs:** APP-36.

APP-35 found two code issues in `CompositionRoot`'s link factories. This task
settles both.

**The duplication is gone.** The three factories repeated the same event pump,
captured-frame relay and `close` almost line for line. They now build a client
and destination each and hand both to one generic
`assembleLink(mode:client:destination:events:translate:sendDTMF:)`. No
behaviour changes: the same calls, through `NetworkClient` rather than the
concrete type.

**`radioEvents` stays unused, on purpose.** Moving the factories onto
`NetworkClient.radioEvents` would have deleted the three translations, but it
would have changed what the operator sees:

- The library's `.connected` carries no codec, so the status panel's codec
  name would need a separate path.
- The app's disconnect prose ("The node ended the call: …") would become the
  library's.
- EchoLink's node name would no longer be shown. The app takes it from
  `nodeAnswered`, which `radioEvents` drops by design, because it arrives
  inside `connect(to:)`.

Each of these would need checking on air again, and the saving is about 90
lines of `switch`. The translation is the app choosing its own wording, not a
gap in the library, and the comments in `CompositionRoot` and `RadioLink` now
say so.

**Done when:** the three factories share one assembler, and the device build and
both test destinations pass with no test changes.

### APP-38 — the website, and the pages App Store Connect links to
**Where:** `currawong`, `docs/`. **Raised by:** the maintainer, 2026-09-23,
while filling in the App Store Connect metadata.

App Store Connect needs a **Privacy Policy URL** (required) and offers an
**Age Suitability URL** (optional, under the age rating). Its questionnaire
calculates **13+**, because the app carries live, unmoderated voice between
people who do not know each other. That rating is correct, and the page
explains it rather than arguing it down. The Support and Marketing URLs point
at the same site.

**The site is static HTML in `docs/`, built with Bootstrap from a CDN**, served
by GitHub Pages at <https://charlesmartin.au/currawong/>. That is the
maintainer's standing style for app sites.

- `docs/index.html`: what the app does, the licence disclosure, a privacy
  summary, and the support route (GitHub issues). Support URL
  `https://charlesmartin.au/currawong/#support`, Marketing URL
  `https://charlesmartin.au/currawong/`.
- `docs/privacy.html`: `APP-25` item 5 written for the public. It uses item 5's
  two statements, kept separate, and says "no account required" nowhere.
- `docs/age-suitability.html`: why 13+, what the app does not have (text chat,
  profiles, purchases), and the licence notice from `APP-33`.
- `docs/.nojekyll`, so Pages serves the HTML as written and does not render the
  Markdown design docs in the same folder as a site.
- `docs/assets/icon-512.png`, copied from the app icon set.

The pages make claims about the app, and **those claims must stay true of the
code**: no analytics or third-party code, the four HTTPS fetches listed in
`APP-25` item 5, what EchoLink's directory receives (callsign, name, location),
and the licence notice's wording. A change to any of those is a change to
`privacy.html` or `age-suitability.html` in the same PR.

**Done when:** the three pages are merged, Pages is enabled for `main` ▸
`/docs` with the site live at the URL above, and all four URLs are entered in
App Store Connect.

**The listing's own text is in `docs/APP-STORE.md`** since 2026-11-15, written
for 1.0.0. It makes the same claims as the pages and is held to the same rule:
a change to what the app does is a change to that file in the same PR.

### APP-40 — a notarised Mac download on GitHub releases
**Where:** `currawong`, `scripts/`. **Raised by:** the maintainer, 2026-09-26,
closing `#43` (`APP-26`) as superseded: most of that PR was LGPL §6 compliance
for an embedded `Codec2.xcframework`, which `APP-31` removed.

`PD-5`'s Developer ID half. TestFlight reaches testers Apple lets in; a
notarised DMG on a GitHub release reaches anyone with a Mac, which suits a
pre-production app. It is the same route IMPSY-AUv3 releases by.

**It runs locally, not in CI.** `scripts/release-macos.sh` (`make
release-macos`) regenerates, archives the `Currawong` scheme, exports with
`method=developer-id`, verifies, notarises and staples the app, and then builds,
signs, notarises and staples a DMG with an `/Applications` link. The signing
identity and notary credentials never leave the maintainer's machine, and a
release that can only be built in CI can only be debugged in CI. The notary
profile defaults to `IMPSY_NOTARY`: a profile is an Apple ID and team, not an
app.

Two project changes:

- **`ENABLE_HARDENED_RUNTIME[sdk=macosx*]: YES`.** Notarisation requires it,
  and the App Store accepts it, so both routes ship one binary. Its microphone
  exception is the `device.audio-input` key APP-32 already added.
- **The export embeds a Developer ID provisioning profile** (`Mac Team Direct
  Provisioning Profile`, created by `-allowProvisioningUpdates`). The script
  refuses to continue without it. `keychain-access-groups` is restricted, and
  `APP-26` found that a bundle claiming it without a profile verifies cleanly
  and is then SIGKILLed on launch.

The script also refuses a build that is not Developer ID signed, lacks the
Hardened Runtime, has lost the sandbox or keychain entitlement, or was built
against the path dependency.

**Measured 2026-09-26, at 0.2.1:** a universal (arm64 + x86_64) app with the
profile embedded. It launches from the export folder. Notary service accepted
both the app and the DMG; `spctl` assesses both as *Notarized Developer ID*.

**Not covered:** Sparkle-style updates (a direct-download user is told about
new versions by nobody), an x86_64 on-air test, and a mention of the download
on the website.

**Done when:** the script is merged and a GitHub release carries a DMG it
built.

### APP-41 — one way to key the radio: the Bluetooth and headset inputs come out
**Where:** `currawong`. **Raised by:** the maintainer, 2026-11-14, preparing a
build for App Review: *"My gut feeling is to just carve out the bluetooth button
learning feature as it was weird to try to get it working."*

The app ships with one PTT input, the on-screen button (`PT-1`). The learned
Bluetooth LE accessory (`PT-2`, `PT-3`) and the headset or remote button
(`PT-4`) are removed from the tree, not hidden behind a flag.

**Why.** The learn flow has met exactly one accessory, and that one mutes its
own button while its Classic side sits in an HFP call (`BU-14`). `PT-4` latches
and takes over the system's play and pause controls. Neither is something to
hand a reviewer, or a stranger, as a way to open a microphone into a repeater.

**Why removed rather than flagged off.** A flag that is off in every shipped
configuration leaves about 1,700 lines and their tests either uncompiled, where
they rot, or compiled and tested but unreachable, which is what `APP-36`
deleted. And the binary must not reference CoreBluetooth at all once the
purpose string goes, or the upload is refused for the missing string. **The
last tree that has all of it is the tag `v0.3.0`**; bringing it back starts
from there, and from `BU-13`, `BU-14` and `BU-17` in `BRINGUP.md`, which are
the expensive part and are not touched by this task.

**What goes:**

- `BLEPTTController`, `PTTMapping` (the learner and the mapping store),
  `BLECentral`, `CoreBluetoothCentral`, `RemoteCommandPTT`, `AccessoryPane`,
  `AccessoryIndicator`, and their tests and fakes.
- `PTTSource` and `PTTSink`. With one input there is nothing to tell apart, so
  the session records *that* a hold is in progress, not what made it.
- The stop reasons, safety notice and banner wording only those inputs could
  produce: `accessoryReleased`, `accessoryLinkLost`, `remoteCommandToggled`,
  and "LATCHED".
- The session's accessory hooks: `onIdleAudioRouteChange`, `onWatchdogUnkey`,
  `isIdleForAccessoryRepair`.
- From `project.yml` and the entitlements: the `bluetooth-central` background
  mode, `NSBluetoothAlwaysUsageDescription`, and the macOS sandbox's
  `device.bluetooth`. The app no longer asks for Bluetooth on either platform.
- The matching sentences in `README.md`, `docs/index.html` and
  `docs/privacy.html`, which `APP-38` requires to stay true of the code.

**What stays, deliberately:**

- **Bluetooth audio.** A headset or speaker-mic is still an audio route, chosen
  by the system; it needs no Bluetooth permission. So the audio policy in
  `AudioIO` — the hand-back between overs, the `.listening` session — is
  untouched, and `BU-13`, `BU-17` and `BU-18` stay open against it. Whether the
  hand-back is still wanted with no button to keep alive is `APP-24`'s
  question, not this task's.
- **The Live Activity** (`SF-4`). See the note below; it is not removed here.
- A mapping or a headset switch saved by an earlier build stays in
  `UserDefaults`, unread. Nothing reads the keys, so nothing clears them.

**Requirements this leaves unmet, and that is recorded rather than argued.**
`PT-2`, `PT-3` and `PT-4` are in the adopted requirements, and `PT-3` is a
MUST. `SF-2` has nothing to apply to. `PD-2` names two background modes and the
app now declares one — a subset, so the rule in `CLAUDE.md` ("`audio` and
`bluetooth-central` only") is not broken, but it describes more than the app
does. Amending any of them is a change to
`swift-hamvoip/docs/DESIGN-REQUIREMENTS.md`, in that repository, and is **not**
done by this task.

**What it changes elsewhere in this plan:**

- `APP-25` item 6: one background mode to explain, not two. Item 7's beta
  brief loses its `BU-13` line about the button only in part — the audio half
  of `BU-13` still applies to a Bluetooth headset.
- `BU-14` is moot while the feature is out. `BU-10`'s staged case — an
  accessory keying a backgrounded app — cannot occur.
- **`SF-4` needs a decision this task does not make.** Transmit drops when the
  app leaves the foreground (`APP-2`), and the on-screen button is now the only
  input, so the Live Activity can only be seen in the moment between locking
  the phone and the drop. It still ends correctly on every path. Whether it is
  worth shipping an extension for that is a separate question.

**Done when:** `make build`, `make test` and `make test-macos` are green, the
archived `Info.plist` has no Bluetooth key and one background mode, and
`grep -ri bluetooth Sources/` finds only audio-route code and comments.

### APP-42 — first run and the channel flow start from who you want to talk to
**Where:** `currawong`. **Raised by:** the maintainer, 2026-11-14: *"onboarding
channels and editing in the UI is still a very strange experience and doesn't
quite line up with how you would expect things to work."*

Implemented 2026-11-14; **what was settled is at the end of this row.**
`APP-19`, `APP-22` and `APP-23` each repaired a step of this flow; what was left
was its shape. The app was built around a form — a blank one — and the operator
is thinking about a station.

**What is strange today, as found in the tree:**

1. **Nothing asks for a callsign.** A first launch opens on "No saved
   channels". The callsign is a field in the middle of the connect form and
   again in Settings, and every mode needs it.
2. **`Add channel` opens an empty form**, and the directories that would fill
   it in are somewhere else: the Stations and Reflectors tabs exist only while
   the selected channel is already of that mode. So the order is: make a
   channel, pick its mode, leave the form, find the tab that has just appeared,
   choose, and be sent back.
3. **Save and Connect are different verbs with three states between them** —
   "Not saved", "Edited", and a draft that survives a quit (`BU-9`). Connect
   may add a channel but never overwrite one. Each rule is defensible and was
   decided on purpose; together they are a model the operator has to learn.
4. **An account the directory needs is on a third screen.** EchoLink's station
   list wants the account password, which lives in Settings, and the empty
   list explains this in a paragraph.
5. **The tab bar changes with the selected channel's mode** — Keypad, Stations
   and Reflectors come and go.

**The direction, as the row was raised:**

- First run asks for the callsign once, before anything else, and nothing
  after that asks again.
- `Add channel` starts with the network, then goes straight to that network's
  directory or its one or two fields. Choosing a station *is* adding the
  channel.
- Edits to a saved channel are saved as they are made. That retires "Not
  saved", "Edited", the draft and the Save button, and it reopens `BU-9`'s
  decision — so it needs the maintainer's yes before any code, because that
  decision was theirs.
- An account is asked for where it is first needed, and stored where it is
  now.

**Constraints that do not move:** the connect form stays the one place a
protocol's fields are edited; views still know only `NetworkClient` and
`RadioMode`; a channel cannot be edited or switched while a link is up; and
nothing that must stay reachable mid-transmission moves (`BU-12`, `APP-15`).

**Depends on:** `APP-41`, which empties a Settings section and a status-panel
slot this task will lay out around.

**Done when:** a new operator with a callsign and nothing else can reach a
listening M17 reflector without opening Settings or typing an address, and the
UI tests that walk the channel lifecycle walk the new one.

**What was settled:**

- **Autosave, with the maintainer's yes (2026-11-14), which reopens and
  replaces `BU-9`'s decision.** `RadioSession.settings` is the selected channel
  and every edit to it is written to the list as it is made, half-typed values
  included; `connect()` is still the validation gate. Save, "Not saved",
  "Edited", the provisional row (`APP-22`) and the draft store are gone. A draft
  an earlier build left in `UserDefaults` is not read and not applied — the
  stored channel is what the operator sees.
- **First run** is `WelcomeView`: the callsign, once, where the panes would be.
  After that the callsign is edited in Settings only; it is no longer on the
  connect form, and neither are EchoLink's operator name and location, which
  moved to Settings with it.
- **`Add channel` is a sheet** (`AddChannelView`): the network, then M17's
  reflector list, EchoLink's station list, or AllStarLink's fields. Choosing a
  module or a station adds the channel and selects it; backing out adds
  nothing, so there is no blank row to clean up (`APP-19`'s fault cannot come
  back). The fields step is `ConnectFormView` itself, bound to a channel the
  sheet holds until `Add`, so the form is still the one place a protocol's
  fields are edited.
- **A channel's network is fixed when it is added.** The mode picker is gone
  from the form.
- **The directories are no longer tabs or panes.** They exist inside
  `Add channel`, so of item 5 only the Keypad still comes and goes with the
  mode. That is left as it is: a keypad that does nothing is worse than one
  that is absent.
- **The EchoLink account password is asked for on the way to the station
  list**, when none is stored, and stored where Settings edits it.
- **The station list is still not fetched unasked** — a listing borrows a
  single-user public proxy. Its empty state is now one button rather than a
  paragraph.
- **Choosing an EchoLink station whose callsign is already a channel updates
  that channel's address** rather than adding a second row, since addresses
  change as stations come and go. This is new behaviour, not a repair.
- **A secret typed and not connected with** is filed in the Keychain when the
  form moves to another channel or the app leaves the foreground, never as an
  empty value.

**Verified in the running app, 2026-11-14 (macOS):** `ChannelLifecycleUITests`
passes — the callsign, a cancelled `Add channel`, a typed M17 channel, an edit
that reaches the row with no Save, and a delete. Its second test,
`testAReflectorChosenFromTheListBecomesAChannel`, is the done-when: a callsign
and one tap in the live reflector list give a channel the link button offers to
connect to. **Still not tried:** the EchoLink route through `Add channel`,
which needs a real account password, and anything on air.

### APP-43 — the copy pass, and the app stops announcing its own name
**Where:** `currawong`. **Raised by:** the maintainer, 2026-11-14: *"The in-app
copy is also a bit unusual and should be refined,"* and *"I'm not sure if a real
app should display its own name so prominently in the UI... that's a bit like
designing it as a website, not as an application."*

Implemented 2026-11-14, after `APP-42`, which deleted or rewrote a good part
of the text this would otherwise have polished. **What was done and what was
left is at the end of this row.**

**What is wrong with the copy, with one example of each:**

- **It explains the mechanism, not the outcome.** *"Stored in the Keychain,
  under your callsign rather than this channel, because one token works on
  every node."* The operator needs "Used for every AllStarLink channel."
- **It uses the app's internal vocabulary.** "The Reflectors pane", "the
  directory does not call it active", "Last transmission ended:
  `routeChanged`" (a raw enum case).
- **It talks to the developer.** *"A short value is the quickest way to prove
  the watchdog works."* *"`hamvoip-cli wt-token` prints one."*
- **Footers are paragraphs.** Most fields carry three or four lines of caption.

**The rules for the pass:**

- One short sentence under a field, or none. Anything longer is either cut or
  moved behind a help affordance.
- Say what happens, in the operator's words. No Keychain, no settings file, no
  type names, no CLI.
- **Safety text is exempt from shortening, not from clarity.** The licence
  notice (`APP-33`), the safety banners and the watchdog explanation keep what
  they need to say; `APP-33`'s wording was settled with care and changes only
  with the maintainer's agreement.
- VoiceOver strings are copy too, and for a VoiceOver user the transmit strip's
  label *is* `SF-4`. They are reviewed in the same pass and their tests move
  with them.

**The name.** The large "Currawong" title and its tagline are drawn only on the
iPhone Session tab (`SessionPane`'s header); Mac and iPad already do without.
It goes, and the channel name takes the title's place. In running text the name
stays where the app is speaking as a party with responsibilities — the licence
notice, and the permission strings the system shows on its behalf — and becomes
"the app", or disappears, everywhere else.

**The website and the store listing follow the app**: a sentence quoted from
the UI in `docs/*.html` changes in the same PR (`APP-38`).

**Done when:** every user-facing string has been read against the rules above,
no screen draws the app's name as a heading, and `make test` and
`make test-macos` are green with the string assertions updated.

**What was done:**

- Captions under fields are one sentence or gone, in the connect form,
  Settings, the two directories and `Add channel`. "Keychain", "pane", "the
  directory does not call it active", `hamvoip-cli` and `rpt.conf` no longer
  appear in anything the operator reads. Secure fields have no placeholder.
- "Last transmission ended:" is followed by words
  (`TransmitStopReason.operatorDescription`), not the case's name.
- Alerts about a credential that could not be saved lead with what it means
  and put the system's error last.
- The "Currawong" title and tagline are gone from the iPhone Session tab; the
  status panel's channel name is the first thing on it, as on Mac and iPad.
  The name is now only in the licence notice, the permission strings, and the
  path "Settings → Currawong → Microphone", which is what iOS calls the entry.

**What was deliberately left:**

- `APP-33`'s licence wording, the two SF-3 safety notices and the watchdog
  notice are unchanged. So is the word "watchdog", which Settings, the banner
  and the notice all use for the same thing.
- The transmit strip's and the PTT button's VoiceOver strings were read and
  kept as they are.
- The alert raised when the microphone cannot be opened still carries the audio
  state. It is diagnostic text in front of an operator, and it is what `BU-10`
  and `BU-13` are being diagnosed from.
- Messages that are an error passed through from the library are shown as the
  library words them.
- `docs/*.html` quoted none of the changed sentences, so the website is
  untouched.

### APP-44 — the app has a tint of its own
**Where:** `currawong`. **Raised by:** the maintainer, 2026-11-14: *"On macos
its picking up the system highlight colour, but on iOS the highlights are all
blue."*

Implemented 2026-11-14. The app declared no accent colour, so iOS fell back to
its stock blue and macOS to whatever the operator had chosen. Neither was a
decision.

**What it is:** an `AccentColor` colour set in the asset catalog, named by
`ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME` in `project.yml`. Amber, from
the icon's family: `#B25E00` in light mode (4.7:1 under white button text) and
`#C97A12` in dark. No view changed; every tinted control already used the
accent colour.

**Why not the icon's own orange.** `#ff8c00` is within a shade of the orange
the app uses for warnings and the safety banner, and a control must not read as
one. The accent is deeper, so the two stay apart.

**macOS keeps the operator's choice.** The asset is only the default there: a
Mac with a highlight colour set in System Settings shows that colour, which is
the platform's rule and is left alone. The Mac the screenshots were taken on
has orange set, so those show the system's orange and not this amber.

**The Live Activity is not tinted by this**; the extension has its own colours,
which are about transmit state.

**Done when:** `make build`, `make test` and `make test-macos` are green and
the screenshot scenes have been looked at in light and dark on iPhone.

### APP-45 — the watchdog defaults to one minute and stops at three
**Where:** `currawong`. **Raised by:** the maintainer, 2026-11-15, after QSO
One 4.2.4 reset its users to hold-to-talk and a 60 s time-out.

Implemented 2026-11-15. `TransmitTimeout.default` is 60 s, down from 180, and
`TransmitTimeout.range` is 5–180 s, down from 5–600.

**Why 60.** Hold-to-talk is the only way to key since `APP-41`, so the watchdog
guards a release edge that never arrives rather than a latched microphone. A
shorter default bounds that fault at little cost: most overs are well under a
minute, and a Web Transceiver operator is a guest on someone else's node.

**Why 180 is the ceiling.** It is a common repeater time-out timer. A longer
limit here is one the far end enforces first.

**Who it changes.** An operator who never set a timeout gets 60 s on the next
launch, because nothing was stored. One who chose a value keeps it, unless it
was over 180 s, which now loads as 180. Nothing is reset or rewritten.

**`SF-1` still says 180 s**, and so does `RadioCore.TransmitWatchdog`. The app
hands the library an explicit number on every connection, so the library's
default never applies here; the requirement's wording is the library repo's to
amend.

**Not taken from QSO One:** its 10 s dead-air cutoff, which exists for latched
microphones, and its headphones-only rule for keying over a station, which
exists for full-duplex audio. Either becomes a question again if a latching
input returns.

**Done when:** `make build`, `make test` and `make test-macos` are green.

## Five refinements raised by QSO One's 2026 releases (APP-46 to APP-50)

Proposed 2026-11-15, none started. The maintainer asked what QSO One's recent
releases suggest for this app "in terms of refinement and simplicity of
workflow", not feature count. Each row records what the code does today, read
on 2026-11-15 against library v0.8.1, so the task starts from a finding rather
than an idea. **Claims marked *inferred* were reasoned from the code and not
run**; settle them first. Order is by what it costs an operator today.

Left out on purpose: QSO One's Active Now (it reports where its own users
transmit, and this app has no server to report to), its Beacon voice network,
weather, net control, and router port mapping.

### APP-46 — a VoiceOver user can key the radio, and hears what it is doing
**Where:** `currawong`. **Prompted by:** QSO One 4.2.4 giving screen reader
users toggle PTT automatically.

**Today.**
- `PushToTalkButton` has a label, a value and a hint, and nothing else: no
  button trait, no accessibility action, no `.allowsDirectInteraction`. Its
  `.accessibilityElement()` hides the "Connect first" subtitle, and a disabled
  button is not announced as disabled.
- *Inferred:* double-tap-and-hold passes the touch through and keys for as
  long as it is held. A plain double-tap keys and drops at once. VoiceOver's
  activate key on macOS does nothing.
- No state change is announced anywhere in `Sources/`. Every state is in text,
  so nothing is colour-only, but an operator hears a change only by moving
  focus to it.
- No test covers the PTT's accessibility. The UI tests press it with a
  synthetic touch.

**First step, before any code:** key the app with VoiceOver on, on an iPhone
and on a Mac, and write down what happens. The rest depends on it.

**Candidates.**
1. `.allowsDirectInteraction` on the button. Keeps hold-to-talk, adds no new
   way to key, and costs one line. It does nothing for macOS or Switch Control.
2. An accessibility action that latches, offered only to assistive
   technology. `beginTransmit()` already ignores a second press while keyed,
   and `endTransmit` is idempotent, so the action is "key if idle, else
   unkey". It needs a new `TransmitStopReason`; `APP-41` removed the last
   latching one.
3. Announcements for transmit start and stop, watchdog expiry, connect and
   disconnect, via `AccessibilityNotification` (iOS 17) or
   `UIAccessibility.post`.

**The safety question candidate 2 reopens.** `APP-41` removed latching input,
and `APP-45` set the watchdog on the grounds that nothing latches. A latch for
assistive technology brings back the microphone nobody is holding. The 60 s
watchdog bounds it. Whether that is enough, or a dead-air cutoff is the price
of a latch, is the maintainer's call and is not made here.

**Done when:** an operator using VoiceOver can connect, key, unkey and
disconnect on both platforms without sighted help, and hears each of those
happen.

### APP-47 — a failed connection says what failed
**Where:** `currawong` for the wording; some causes need the library first.
**Prompted by:** QSO One 3.8.5 and 4.2.7 replacing misleading failures with
plain ones.

**Today.** `RadioSession.connect` shows `"Could not connect"` with the
library's error description verbatim. Distinct causes that read alike or wrong:

| Cause | What the operator reads |
|---|---|
| IAX2 wrong secret | `the node rejected the call: No authority found (cause code 50)` |
| IAX2 account not authorised | `the node rejected the call, giving no reason` |
| IAX2 host unreachable, or node silent | `the node did not answer within …` for both |
| EchoLink station offline, busy, or ignoring us | `the node did not answer — no reply to the SDES that opens a session` for all three |
| EchoLink proxy password wrong, proxy down, or proxy in use | `proxy: the proxy stream closed` for all three |
| M17 refused | `reflector refused the connection (NACK) for module 'X'` |

- *Inferred:* an IAX2 call that fails while connecting can raise a second
  alert, "Disconnected / The node ended the call: …", which blames the node
  for our own timeout. Both `connect`'s catch and the `.disconnected` event
  present.
- A dead IAX2 link is reported as "The node ended the call: reliable
  transport failed", which blames the node for a lost network.

**What the app can do alone.** Map each library error to a sentence that says
what to check, and keep the library's text as detail. For the two IAX2
rejections that means saying both things it might be, because `OQ-10` records
that the two fail at nearly the same place and cannot be told apart from the
client. Suppress the second alert.

**What needs the library.** Telling "no network" from "no answer" (the
transports ignore `.waiting`), and telling an EchoLink proxy's refused
password from a closed stream. The app must not guess at either; raise them
there.

**Done when:** every row above has wording that names what the operator
should check, a test per row, and no failure raises two alerts.

**The app's half was implemented 2026-11-15.** `ConnectFailure` carries advice
and the library's words; `CompositionRoot.connectFailure(iax2:…)`, `(m17:)`
and `(echoLink:)` do the mapping and `assembleLink` applies it. Where the
library cannot tell two causes apart, the advice names both. The second alert
was real in the order `testAFailedConnectIsReportedOnce` produces, and is
gone: the session ignores link loss while its own `connect` is in flight. A
dead IAX2 link no longer reads "The node ended the call".

**Still open, both the library's:** telling "no network" from "no answer",
and a refused EchoLink proxy password from a closed stream.

### APP-48 — check my audio
**Where:** `currawong`. **Prompted by:** QSO One 3.8.5's per-network audio
test that rates a voice hot, good or quiet.

**Today.** Most of it exists.
- The transmit meter reads peak dBFS, 50 times a second, after gain, with
  clip detection (`AudioLevel.swift`). `LevelMeterView.Zone` already names the
  verdicts: below −30 too quiet, −30 to −6 good, −6 to −1 hot, above that
  clipping.
- The meter holds only a decaying instantaneous peak. **Nothing accumulates a
  reading over an over**, which is the one missing piece.
- Echo destinations: EchoLink's `*ECHOTEST*`, which the station browser
  already marks "Test service", and AllStarLink's public parrot `55553`
  (`BRINGUP.md`). **M17 has none confirmed**; the library's `M17-6` is open on
  it.

**Smallest version.** A verdict after every over, on any channel: one word
from the over's peak distribution, shown where the meter is, with "raise the
gain" or "lower it" when it is not good. No test destination, no new
connection, and it works in all three modes.

**Larger version.** A "Check my audio" entry that dials the echo destination
for the current mode from an unsaved `NodeSettings`. It still needs the
operator's credentials for that mode, and `*ECHOTEST*` and `55553` are other
people's services, so it should end the call itself after one over.

**Recommendation:** ship the smallest version first; it is the verdict that
is new, and the destination is a convenience on top.

**Done when:** after an over the operator is told in one word how they
sounded, and the thresholds are tested against recorded levels.

**The smallest version was implemented 2026-11-15.** `OverLevelAccumulator`
collects frame peaks beside the transmit meter; `RadioSession.lastOverVerdict`
is set when an over ends and cleared on the next press; `OverVerdictView`
shows it under the meter. The verdict is the level the loudest tenth of
frames reached, on the meter's zones; three clipped frames make it clipping;
under half a second of sound gets none.

**Not done.** The thresholds are tested with synthetic frames, **not recorded
levels**, and have not been tuned on air, so the second half of "done when"
is still owed. The view has not been looked at on a device. The larger
version, a "Check my audio" entry that dials an echo destination, is not
started.

### APP-49 — a saved channel says whether anyone is there
**Where:** `currawong`. **Prompted by:** QSO One 4.2.0's favourites list with
live activity.

**Today.** `ChannelRow` shows name, mode, destination, and a connection label
for the connected channel only. It has no input for pre-connect status, and
nothing fetches any.

**What each mode could offer.**
- **AllStarLink.** `NodeLookup` already fetches `api/stats/<node>` on demand
  and reads `isActive`. The same response carries `keyed` and a linked-nodes
  tree, unread. `APP-7` noted this and left it: "it is not a task yet."
- **M17.** The host file carries no activity. A reflector's own status feed
  would, where one exists; there is no common one, which is why the browser
  links to the dashboard instead.
- **EchoLink.** The directory carries `ON` and `BUSY`, but fetching it costs a
  proxied session, and public proxies are single-user. Not on a timer.

**Constraints.**
- The App Store answer is "Data Not Collected" and `docs/privacy.html` must
  stay true. Polling a third party's status endpoint tells it the operator's
  address and which node they watch, so this changes that page.
- Fetch when the list appears and on pull-to-refresh, never in the background.

**Recommendation:** AllStarLink only, first: one fetch per saved node when
the list appears, showing "active", "keyed" or nothing. Decide the other two
modes after seeing whether it earns its place.

**Done when:** an AllStarLink row shows whether the node is up and whether it
is keyed, with the time of the reading, and `privacy.html` says so.

### APP-50 — the link survives a change of network, or says plainly that it did not
**Where:** the library first, then `currawong`. **Prompted by:** QSO One's
run of fixes for Wi-Fi to cellular handover and AllStar recovery after drops.

**Today.**
- Neither repo monitors the network path. The transports act on `.ready`,
  `.failed` and `.cancelled` and ignore `.waiting`.
- **IAX2** sends no keepalive of its own. A dead link is noticed when one of
  our full frames goes unacknowledged, about 15 s. *Inferred:* a session that
  is only listening may never notice.
- **M17** notices in 30 s, on missing reflector PINGs.
- **EchoLink** relies on the proxy's TCP connection failing, with no
  keepalive set. *Inferred:* the delay is the operating system's.
- Transmit is dropped on every detected loss. *Inferred:* until detection,
  audio goes into a dead path with only the watchdog (`SF-1`) as the limit.
- Nothing reconnects. The operator presses "Reconnect to <name>".

**First step:** stage it. Connect in each mode on a phone, turn Wi-Fi off,
and time what the app shows. The inferred rows above are the ones to settle.

**Candidates.**
1. Path monitoring in the library's transport, reported through
   `NetworkClient` as an event. This is the library's task; from here it is a
   request.
2. In the app, on a path change during a session: drop transmit at once, say
   "Network changed", and reconnect once to the same channel. Receive-only
   reconnection is safe. **Reconnection must never resume a transmission.**
3. An IAX2 keepalive, also the library's.

**Done when:** on a staged handover in each mode the app notices within a few
seconds, never transmits into the dead path past that, and either is linked
again or says why not.

### APP-51 — a reflector list ships with the app
**Prompted by:** `BU-29`. The M17 chooser depended wholly on a file somebody
else publishes, so a fault there left a new user with nowhere to go.

**Delivered.** `Sources/Currawong/M17Hosts.json` is a verbatim copy of the
published host file. `ReflectorBrowser` offers it from the first load until a
fetch succeeds. If the fetch fails or is cancelled the copy stays, with its date
and a note that some reflectors may have moved. It does not count as having the
list, so the pane tries again when it reappears. `make reflectors` refreshes the
copy, and a unit test checks that it parses and contains M17-CBR module A, which
the App Review notes rely on. The data is CC BY 4.0 and the pane already carries
the credit.

**Still to do:** see it on an iPad in Airplane Mode.

### APP-52 — the work can be done from cloud sessions
**Prompted by:** the move to doing most of the work in Claude cloud sessions,
which run on Linux and cannot build the app.

**Delivered.**
- The iOS tests run on every pull request, on iOS 18 and iOS 27, beside the
  macOS job. `BU-20` records what skipping them cost: a green PR and a red
  `main`. It matters more now that each merge goes to testers (`APP-25`).
- CI builds the versions in `ci_scripts/Package.resolved`, as Xcode Cloud does,
  and fails if that file does not satisfy `project.yml`.
- The `CI` workflow takes a `library_ref`, to try the app against a library
  branch before it is released.
- `scripts/bump-library.py` moves the app to a library release without Xcode.
- `AudioLevelTests` no longer reads the real clock. A stalled runner let the
  meter decay between two lines and failed the nightly run of 2026-12-31.

**Still to do:** make the CI jobs required checks on `main`, in GitHub's
settings. `testReplyAudioArrivingDuringTheLingerDefersTheHandback` still fails
when a runner stalls for longer than its 20 s budget (`BU-20`, part 3), so that
wants settling first.

### APP-53 — sign in to AllStarLink, whose tokens now admit one call each ✅ DONE
**Depends on:** library IAX-14, released. **Prompted by:** AllStarLink replacing
Web Transceiver's login with App Authentication (its standard ASL002). Apps on
the older login stop working on 2027-06-03.

**Built.**
- A channel set to **AllStarLink account**, formerly Web Transceiver, asks for a
  token at every connection. Cancelling while it is being fetched places no call.
- The operator signs in once, in Settings or in the channel's details. The
  password is kept in the Keychain, which the maintainer decided on 2027-01-01:
  without it, every connection would have to ask. `APP-12` kept only the token.
- The pasted-token field is gone, since a token is spent by the first call. The
  old saved token is deleted when the operator signs in.
- A random ID for the installation goes with each request, as ASL002 asks.

**Not done: a move for existing users.** Their saved token cannot be exchanged
for the new kind, so everyone using Web Transceiver signs in again.

The login itself was tried live on 2027-01-02 with the library's `hamvoip-cli`,
receive-only. It worked against the maintainer's node both before that node was
updated for ASL002 and after (swift-hamvoip PR #68).

**Confirmed by the maintainer on a device, 2027-01-02:** the app connects,
transmits and receives over this login, on two different nodes.

### APP-54 — tester notes cannot be forgotten
**Prompted by:** the maintainer, 2027-01-02: the notes that go out with each
build should change as part of each PR, and nothing checked that they did.

**Delivered.** The `Tester notes` CI job runs `scripts/check-tester-notes.py`,
which fails a pull request that changes the app and not
`TestFlight/WhatToTest.en-US.txt`, unless a commit says `Nothing to test: <why>`.
`CLAUDE.md` says when an item leaves the notes.
