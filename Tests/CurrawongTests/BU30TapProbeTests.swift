// SPDX-License-Identifier: Apache-2.0
//
// A probe for BU-30, not a regression test. It drives the real audio path, so
// it needs an input device and microphone access, and it is compiled only when
// `BU30_PROBE` is set (see `.github/workflows/bu30-probe.yml`). A case that
// reproduces the fault terminates the test process: read the log, where the
// exception's reason is printed.

#if BU30_PROBE && os(iOS)

import AVFAudio
import RadioCore
import XCTest

@testable import Currawong

@MainActor
final class BU30TapProbeTests: XCTestCase {
    private func say(_ text: String) {
        print("BU30 \(name) | \(text)")
        fflush(stdout)
    }

    private func pause(_ seconds: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    private func state() -> String { AudioPipelineIO.audioStateDescription() }

    // MARK: - Through the app's own audio path

    /// What connecting does, up to the point where PTT is available.
    private func connected() async throws -> AudioPipelineIO {
        let audio = AudioPipelineIO()
        let granted = await audio.requestRecordPermission()
        say("permission=\(granted) \(state())")
        try audio.configureSession()
        let outcome = await audio.warmUpInput()
        say("warmUp=\(outcome) \(state())")
        return audio
    }

    private final class FrameCount: @unchecked Sendable {
        private let lock = NSLock()
        private var count = 0
        func add() { lock.lock(); count += 1; lock.unlock() }
        var value: Int { lock.lock(); defer { lock.unlock() }; return count }
    }

    /// What a PTT press does, on the main actor as in `RadioSession`.
    private func press(_ audio: AudioPipelineIO) async throws {
        let frames = FrameCount()
        await audio.prepareForCapture()
        say("pressing: \(state())")
        try audio.startCapture { _ in frames.add() }
        await audio.settleRoute()
        await pause(1)
        audio.stopCapture()
        say("SURVIVED frames=\(frames.value) \(state())")
        XCTAssertGreaterThan(frames.value, 0, "the microphone opened but delivered nothing")
    }

    func testPressWithoutWarmUp() async throws {
        let audio = AudioPipelineIO()
        _ = await audio.requestRecordPermission()
        try audio.configureSession()
        try await press(audio)
    }

    func testPressInsideTheLinger() async throws {
        let audio = try await connected()
        try await press(audio)
    }

    func testPressAfterTheLingerInSilence() async throws {
        let audio = try await connected()
        await pause(5)
        try await press(audio)
    }

    func testPressInsideTheLingerAfterReceivedAudio() async throws {
        let audio = try await connected()
        for _ in 0..<50 {
            audio.enqueuePlayback([Int16](repeating: 0, count: 160))
            await pause(0.02)
        }
        try await press(audio)
    }

    func testPressAfterTheLingerThenReceivedAudio() async throws {
        let audio = try await connected()
        await pause(5)
        for _ in 0..<50 {
            audio.enqueuePlayback([Int16](repeating: 0, count: 160))
            await pause(0.02)
        }
        try await press(audio)
    }

    /// `AudioPipeline.stop()` gives up on the engine after 0.1 s. Here the
    /// engine is held for longer than that, by converting a very long block of
    /// received audio, so the release leaves its tap on the bus.
    func testPressAfterAReleaseThatCouldNotReachTheEngine() async throws {
        let audio = try await connected()
        try audio.startCapture { _ in }
        await pause(0.5)
        let hold = Task.detached {
            audio.enqueuePlayback([Int16](repeating: 0, count: 8_000_000))
        }
        await pause(0.1)
        let began = Date()
        audio.stopCapture()
        let stopTook = Date().timeIntervalSince(began)
        await hold.value
        say("release took \(stopTook)s, engine held for \(Date().timeIntervalSince(began))s more")
        XCTAssertGreaterThan(stopTook, 0.09, "the engine was not busy, so this proves nothing")
        try await press(audio)
    }

    // MARK: - The bare engine, with its formats printed

    private func formats(_ engine: AVAudioEngine) -> String {
        "running=\(engine.isRunning) node=\(engine.inputNode.outputFormat(forBus: 0)) "
            + "hardware=\(engine.inputNode.inputFormat(forBus: 0))"
    }

    private func bareEngine() -> (AVAudioEngine, AVAudioPlayerNode) {
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        engine.attach(player)
        engine.connect(
            player, to: engine.mainMixerNode,
            format: AVAudioFormat(standardFormatWithSampleRate: rate > 0 ? rate : 48_000, channels: 1))
        return (engine, player)
    }

    private func runBare(
        startOutputFirst: Bool, install: (AVAudioEngine) throws -> Void
    ) async throws {
        _ = await AudioPipelineIO().requestRecordPermission()
        try AudioPipeline.activateSession(.radio)
        let (engine, _) = bareEngine()
        for round in 1...2 {
            if startOutputFirst {
                try engine.start()
                await pause(0.5)
            }
            say("round \(round) before install: \(formats(engine))")
            try install(engine)
            say("round \(round) installed: \(formats(engine))")
            if !engine.isRunning { try engine.start() }
            await pause(0.5)
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        say("SURVIVED")
    }

    func testBareOldCallOnStoppedEngine() async throws {
        try await runBare(startOutputFirst: false) { engine in
            engine.inputNode.installTap(onBus: 0, bufferSize: 1_024, format: nil) { _, _ in }
        }
    }

    func testBareOldCallOnRunningEngine() async throws {
        try await runBare(startOutputFirst: true) { engine in
            engine.inputNode.installTap(onBus: 0, bufferSize: 1_024, format: nil) { _, _ in }
        }
    }

    #if BU30_SDK27
        func testBareNewCallOnStoppedEngine() async throws {
            guard #available(iOS 27.0, *) else { throw XCTSkip("needs iOS 27") }
            try await runBare(startOutputFirst: false) { engine in
                try engine.inputNode.installAudioTap(
                    onBus: 0, bufferSize: 1_024, format: nil) { _, _ in }
            }
        }

        /// Whether the new call reports a refusal as a Swift error: a second
        /// tap on one bus is refused every time.
        func testNewCallThrowsForASecondTap() async throws {
            guard #available(iOS 27.0, *) else { throw XCTSkip("needs iOS 27") }
            _ = await AudioPipelineIO().requestRecordPermission()
            try AudioPipeline.activateSession(.radio)
            let (engine, _) = bareEngine()
            let node = engine.inputNode
            try node.installAudioTap(onBus: 0, bufferSize: 1_024, format: nil) { _, _ in }
            XCTAssertThrowsError(
                try node.installAudioTap(onBus: 0, bufferSize: 1_024, format: nil) { _, _ in }
            ) { say("second tap threw: \($0)") }
        }
    #endif
}

#endif
