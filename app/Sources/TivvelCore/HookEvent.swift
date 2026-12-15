import Foundation

public struct HookEvent: Decodable {
    public let hookEventName: String
    public let sessionId: String?
    public let cwd: String?
    public let toolName: String?
    public let notificationType: String?
    public let message: String?

    public init(hookEventName: String, sessionId: String?, cwd: String?, toolName: String?, notificationType: String?, message: String?) {
        self.hookEventName = hookEventName
        self.sessionId = sessionId
        self.cwd = cwd
        self.toolName = toolName
        self.notificationType = notificationType
        self.message = message
    }

    private enum CodingKeys: String, CodingKey {
        case hookEventName = "hook_event_name"
        case sessionId = "session_id"
        case cwd
        case toolName = "tool_name"
        case notificationType = "notification_type"
        case message
    }
}
