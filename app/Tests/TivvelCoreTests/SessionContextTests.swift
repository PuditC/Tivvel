import XCTest
@testable import TivvelCore

final class SessionContextTests: XCTestCase {
    func testTerminalContextFromBothHookGenerations() {
        let expected = SessionContext(pid: 42, bundleID: "com.apple.Terminal", termProgram: "Apple_Terminal",
                                      tty: "ttys004", itermSessionID: "w1t0p0:session")
        for prefix in ["X-DeskPet-", "X-Tivvel-"] {
            let headers = ["PID: 42", "Bundle: com.apple.Terminal", "Term: Apple_Terminal",
                           "TTY:   ttys004", "ITerm: w1t0p0:session"].map { prefix + $0 }
            XCTAssertEqual(SessionContext(headerLines: headers[...]), expected)
        }
    }

    func testCurrentHeaderWinsPerFieldRegardlessOfCaseOrOrder() {
        let context = SessionContext(headerLines: ["x-tIVvel-PID: 7", "X-DeskPet-PID: 99", "x-deskpet-tty: ttys001"])
        XCTAssertEqual(context, SessionContext(pid: 7, tty: "ttys001"))
    }

    func testFocusTargetPrioritisesOldestInputThenDoneThenLatestBusy() {
        let clock = Clock(); let tracker = SessionTracker(now: { clock.now })
        let terminal = SessionContext(pid: 7, bundleID: "com.apple.Terminal", tty: "ttys001")
        tracker.handle(HookEvent(hookEventName: "PreToolUse", sessionId: "busy", cwd: "/p/b", toolName: "Edit", notificationType: nil, message: nil), context: terminal)
        clock.advance(1)
        tracker.handle(HookEvent(hookEventName: "Stop", sessionId: "done", cwd: "/p/d", toolName: nil, notificationType: nil, message: nil))
        clock.advance(1)
        tracker.handle(HookEvent(hookEventName: "PermissionRequest", sessionId: "input", cwd: "/p/i", toolName: nil, notificationType: nil, message: nil), context: terminal)
        XCTAssertEqual(tracker.focusTarget()?.sessionId, "input")
        XCTAssertEqual(tracker.focusTarget()?.context, terminal)
        tracker.handle(HookEvent(hookEventName: "SessionEnd", sessionId: "input", cwd: nil, toolName: nil, notificationType: nil, message: nil))
        XCTAssertEqual(tracker.focusTarget()?.sessionId, "done")
        tracker.markSeen(sessionId: "done")
        XCTAssertEqual(tracker.focusTarget()?.sessionId, "busy")
    }
    func testEmptyContextDoesNotReplaceLatestUsefulContext() {
        let tracker = SessionTracker(); let context = SessionContext(pid: 4, bundleID: "com.apple.Terminal")
        tracker.handle(HookEvent(hookEventName: "PermissionRequest", sessionId: "a", cwd: nil, toolName: nil, notificationType: nil, message: nil), context: context)
        tracker.handle(HookEvent(hookEventName: "PermissionRequest", sessionId: "a", cwd: nil, toolName: nil, notificationType: nil, message: nil), context: SessionContext())
        XCTAssertEqual(tracker.focusTarget()?.context, context)
    }
}
