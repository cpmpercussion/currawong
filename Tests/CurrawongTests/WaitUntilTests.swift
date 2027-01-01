// SPDX-License-Identifier: Apache-2.0

import XCTest

/// The helper every asynchronous test here waits with.
@MainActor
final class WaitUntilTests: XCTestCase {

    /// A runner that stops scheduling the process for longer than the timeout
    /// has not shown that the condition never arrives: the work that brings it
    /// about was stopped too, and needs time to run after the stall.
    func testAStallLongerThanTheTimeoutDoesNotUseItUp() async {
        var polls = 0
        await waitUntil("the condition arrives after the stall", timeout: 0.5) {
            polls += 1
            if polls == 1 { Thread.sleep(forTimeInterval: 1) }
            return polls >= 4
        }
        XCTAssertEqual(polls, 4)
    }

    func testAConditionThatNeverArrivesStillFails() async {
        XCTExpectFailure("the wait must report a real timeout")
        await waitUntil("something that never happens", timeout: 0.2) { false }
    }
}
