import Foundation

public enum PetState: String, Hashable {
    case idle, thinking, working, input, done
}

public struct Snapshot: Equatable {
    public let state: PetState
    public let counts: [PetState: Int]
    public let project: String?

    public init(state: PetState, counts: [PetState: Int], project: String?) {
        self.state = state
        self.counts = counts
        self.project = project
    }
}

public struct SessionContext: Equatable {
    public var pid: Int?
    public var bundleID: String?
    public var termProgram: String?
    public var tty: String?
    public var itermSessionID: String?

    public init(pid: Int? = nil, bundleID: String? = nil, termProgram: String? = nil, tty: String? = nil, itermSessionID: String? = nil) {
        self.pid = pid; self.bundleID = bundleID; self.termProgram = termProgram; self.tty = tty; self.itermSessionID = itermSessionID
    }

    public init(headerLines: ArraySlice<String>) {
        var headers: [String: String] = [:]
        for line in headerLines {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            headers[name] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        func value(_ field: String) -> String? {
            headers["x-tivvel-" + field] ?? headers["x-deskpet-" + field]
        }
        self.init(pid: value("pid").flatMap(Int.init), bundleID: value("bundle"),
                  termProgram: value("term"), tty: value("tty"), itermSessionID: value("iterm"))
    }

    var hasValue: Bool { pid != nil || [bundleID, termProgram, tty, itermSessionID].contains { !($0 ?? "").isEmpty } }
}

public final class SessionTracker {
    private struct Session {
        var state: PetState
        var project: String?
        var lastEvent: Date
        var enteredState: Date
        var fallbackAt: Date?
        var context: SessionContext?
    }

    private let now: () -> Date
    private let workingToThinkingDelay: TimeInterval
    private let staleAfter: TimeInterval
    private var sessions: [String: Session] = [:]
    private var busy = false

    public private(set) var lastBusyAt: Date?

    public init(now: @escaping () -> Date = { Date() }, workingToThinkingDelay: TimeInterval = 1.5, staleAfter: TimeInterval = 900) {
        self.now = now
        self.workingToThinkingDelay = workingToThinkingDelay
        self.staleAfter = staleAfter
    }

    public var isBusy: Bool { busy }
    public var inputSessionIds: Set<String> { Set(sessions.compactMap { $0.value.state == .input ? $0.key : nil }) }

    public var snapshot: Snapshot {
        var counts: [PetState: Int] = [:]
        for session in sessions.values { counts[session.state, default: 0] += 1 }
        let leadState = [PetState.input, .done, .working, .thinking, .idle].first { counts[$0] != nil } ?? .idle
        let candidates = sessions.values.filter { $0.state == leadState }
        let lead: Session?
        if leadState == .input || leadState == .done {
            lead = candidates.min { $0.enteredState < $1.enteredState }
        } else {
            lead = candidates.max { $0.lastEvent < $1.lastEvent }
        }
        return Snapshot(state: leadState, counts: counts, project: lead?.project)
    }

    public func handle(json: Data) throws {
        try handle(json: json, context: nil)
    }

    public func handle(json: Data, context: SessionContext?) throws { handle(try JSONDecoder().decode(HookEvent.self, from: json), context: context) }

    public func handle(_ event: HookEvent) { handle(event, context: nil) }

    public func handle(_ event: HookEvent, context: SessionContext?) {
        let recognized = ["SessionStart", "SessionEnd", "UserPromptSubmit", "PreToolUse", "PostToolUse", "PermissionRequest", "Notification", "Stop"]
        guard recognized.contains(event.hookEventName) else { return }
        let time = now()
        let id = event.sessionId ?? "unknown"
        if event.hookEventName == "SessionEnd" {
            sessions.removeValue(forKey: id)
            updateBusy(at: time)
            return
        }

        var session = sessions[id] ?? Session(state: .idle, project: nil, lastEvent: time, enteredState: time, fallbackAt: nil, context: nil)
        if let cwd = event.cwd, !cwd.isEmpty {
            session.project = URL(fileURLWithPath: cwd).lastPathComponent
        }
        session.lastEvent = time
        if context?.hasValue == true { session.context = context }

        switch event.hookEventName {
        case "SessionStart": setState(.idle, for: &session, at: time)
        case "UserPromptSubmit": setState(.thinking, for: &session, at: time)
        case "PreToolUse":
            session.fallbackAt = nil
            setState((event.toolName == "AskUserQuestion" || event.toolName == "ExitPlanMode") ? .input : .working, for: &session, at: time)
        case "PostToolUse":
            if session.state == .input {
                setState(.thinking, for: &session, at: time)
            } else if session.state == .working {
                session.fallbackAt = time.addingTimeInterval(workingToThinkingDelay)
            }
        case "PermissionRequest": setState(.input, for: &session, at: time)
        case "Notification":
            if event.notificationType != "idle_prompt" { setState(.input, for: &session, at: time) }
        case "Stop": setState(.done, for: &session, at: time)
        default: break
        }
        sessions[id] = session
        updateBusy(at: time)
    }

    public func focusTarget() -> (sessionId: String, project: String?, context: SessionContext?)? {
        let inputs = sessions.filter { $0.value.state == .input }
        if let chosen = inputs.min(by: { $0.value.enteredState < $1.value.enteredState }) { return (chosen.key, chosen.value.project, chosen.value.context) }
        let done = sessions.filter { $0.value.state == .done }
        if let chosen = done.min(by: { $0.value.enteredState < $1.value.enteredState }) { return (chosen.key, chosen.value.project, chosen.value.context) }
        let active = sessions.filter { $0.value.state == .thinking || $0.value.state == .working }
        if let chosen = active.max(by: { $0.value.lastEvent < $1.value.lastEvent }) { return (chosen.key, chosen.value.project, chosen.value.context) }
        return nil
    }

    public func markSeen(sessionId: String) {
        guard var session = sessions[sessionId], session.state == .done else { return }
        setState(.idle, for: &session, at: now()); sessions[sessionId] = session
    }

    public func tick() {
        let time = now()
        for id in sessions.keys {
            guard var session = sessions[id] else { continue }
            if session.state == .working, let fallback = session.fallbackAt, time >= fallback {
                setState(.thinking, for: &session, at: time)
            }
            if (session.state == .thinking || session.state == .working), time.timeIntervalSince(session.lastEvent) > staleAfter {
                setState(.idle, for: &session, at: time)
            }
            sessions[id] = session
        }
        updateBusy(at: time)
    }

    private func setState(_ state: PetState, for session: inout Session, at time: Date) {
        if session.state != state { session.enteredState = time }
        session.state = state
        if state != .working { session.fallbackAt = nil }
    }

    private func updateBusy(at time: Date) {
        let newBusy = sessions.values.contains { $0.state == .thinking || $0.state == .working }
        if busy && !newBusy { lastBusyAt = time }
        busy = newBusy
    }
}
