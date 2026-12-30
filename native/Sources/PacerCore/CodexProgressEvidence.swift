import Foundation

/// Only the dedicated Pacer tool can report progress. The estimate is accepted
/// after an observed successful result, never from a prompt or assistant text.
enum CodexProgressEvidence {
    static let server = "herdrpulse_progress"
    static let tool = "report_progress"
    static let qualified = "mcp__herdrpulse_progress__report_progress"
    /// What every reporter's reply to an accepted estimate starts with.
    static let receipt = "herdrpulse-progress:accepted"
    /// The current reply, which also asks for the next report. Earlier
    /// reporters replied with the bare receipt; both count, and nothing else.
    static let acknowledgment = ProgressPrompt.acknowledgement
    static func isReceipt(_ text: String?) -> Bool { text == receipt || text == acknowledgment }
    private static func isReceipt(_ view: JSONFieldView?) -> Bool {
        view?.matchesStringLiteral(receipt) == true || view?.matchesStringLiteral(acknowledgment) == true
    }

    static func matches(name: String?, namespace: String?) -> Bool {
        (name == qualified && (namespace == nil || namespace == "")) ||
            (name == tool && [server, "mcp__" + server].contains(namespace ?? ""))
    }

    static func integer(_ raw: Any?) -> Int? {
        guard let number = raw as? NSNumber,
              !["d", "f"].contains(String(cString: number.objCType)),
              let encoded = try? JSONSerialization.data(withJSONObject: number, options: [.fragmentsAllowed]),
              let view = try? JSONFieldView.document(encoded, maximumBytes: 3),
              let value = view.integer(), (0...100).contains(value) else { return nil }
        return value
    }

    static func percent(_ arguments: Any?) -> Int? {
        if let arguments = arguments as? [String: Any], arguments.count == 1 { return integer(arguments["percent"]) }
        guard let text = arguments as? String, text.utf8.count <= 128,
              let view = try? JSONFieldView.document(Data(text.utf8), maximumBytes: 128) else { return nil }
        return percent(view)
    }

    static func percent(_ view: JSONFieldView?) -> Int? {
        guard let view, view.isObject, let fields = try? view.fields(maximumCount: 1), fields.count == 1,
              let value = fields["percent"]?.integer(), (0...100).contains(value) else { return nil }
        return value
    }

    static func percentInToolArguments(_ view: JSONFieldView?) -> Int? {
        if view?.isObject == true { return percent(view) }
        guard let raw = view?.string(limit: 128),
              let json = try? JSONFieldView.document(Data(raw.utf8), maximumBytes: 128) else { return nil }
        return percent(json)
    }

    static func isAcknowledgment(_ output: Any?) -> Bool {
        if let text = output as? String { return isReceipt(text) }
        guard let items = output as? [[String: Any]], (1...2).contains(items.count), let item = items.last else { return false }
        if items.count == 2 {
            guard items[0]["type"] as? String == "input_text", let prefix = items[0]["text"] as? String,
                  prefix.utf8.count <= 128, prefix.hasPrefix("Wall time: "), prefix.hasSuffix("\nOutput:") else { return false }
        }
        return ["input_text", "text"].contains(item["type"] as? String ?? "") && isReceipt(item["text"] as? String)
    }

    static func isReportItem(_ item: [String: Any]) -> Bool {
        ["mcpToolCall", "mcp_tool_call", "McpToolCall"].contains(item["type"] as? String ?? "") &&
            item["server"] as? String == server && item["tool"] as? String == tool
    }

    static func itemPercent(_ item: [String: Any]) -> Int? {
        guard isReportItem(item), ["completed", "Completed"].contains(item["status"] as? String ?? ""),
              let result = item["result"] as? [String: Any], result["isError"] as? Bool != true,
              result["is_error"] as? Bool != true, isAcknowledgment(result["content"]) else { return nil }
        return percent(item["arguments"])
    }

    static func resultAccepted(_ view: JSONFieldView?) -> Bool {
        guard let view, view.isObject, let fields = try? view.fields(["content", "isError", "is_error"]),
              fields["isError"]?.boolean() != true, fields["is_error"]?.boolean() != true,
              let items = try? fields["content"]?.elements(maximumCount: 1), items.count == 1,
              let item = try? items[0].fields(["type", "text"]) else { return false }
        return item["type"]?.string(limit: 16) == "text" && isReceipt(item["text"])
    }

    static func textReceiptAccepted(_ view: JSONFieldView?) -> Bool {
        if isReceipt(view) { return true }
        guard let item = try? view?.fields(["type", "text", "isError", "is_error"]),
              item["type"]?.matchesStringLiteral("text") == true,
              item["isError"]?.boolean() != true, item["is_error"]?.boolean() != true else { return false }
        return isReceipt(item["text"])
    }

    enum LogReport {
        case completed(Int)
        case call(id: String, percent: Int)
        case result(id: String, accepted: Bool)
        case invalid
    }

    // 无关事件继续交给会话处理。格式错误的进度消息也要消费，避免误判为普通工具调用。
    static func logReport(outer: String?, payload: [String: Any], pending: [String: CodexTurnSteps.Report]) -> LogReport? {
        let kind = payload["type"] as? String
        if outer == "event_msg", kind == "item_completed", let item = payload["item"] as? [String: Any], isReportItem(item) {
            guard let value = itemPercent(item) else { return .invalid }
            return .completed(value)
        }
        if kind == "pacer_progress" {
            guard let value = integer(payload["percent"]) else { return .invalid }
            return .completed(value)
        }
        let id = identifier(payload["call_id"])
        let call = outer == "response_item" && kind == "function_call" &&
            matches(name: payload["name"] as? String, namespace: payload["namespace"] as? String)
        if call || kind == "pacer_progress_call" {
            guard let id, let value = call ? percent(payload["arguments"]) : integer(payload["percent"]) else { return .invalid }
            return .call(id: id, percent: value)
        }
        guard kind == "pacer_progress_result" || (outer == "response_item" && kind == "function_call_output") else { return nil }
        let accepted = (kind == "pacer_progress_result" && payload["accepted"] as? Bool == true) || isAcknowledgment(payload["output"])
        guard kind == "pacer_progress_result" || accepted || id.flatMap({ pending[$0] }) != nil else { return nil }
        guard let id else { return .invalid }
        return .result(id: id, accepted: accepted)
    }

    /// Match modern turn IDs and older bounded IDs without guessing ownership.
    static func identifier(_ raw: Any?) -> String? {
        guard let value = raw as? String, !value.isEmpty, value.utf8.count <= 256,
              value.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 46, 58, 95].contains($0) }) else { return nil }
        return value
    }
}

struct CodexTurnSteps: Equatable, Sendable {
    struct Report: Equatable, Sendable { let percent: Int; let at: Date }
    var reports: [String: Report] = [:]
    var tools: [String: Date] = [:]
    var waits: [String: Date] = [:]
    var foregroundItems: Set<String> = []
    var blockingCalls: Set<String> = []
    var blockingFlags: Set<String> = []

    var isBlocked: Bool { !blockingCalls.isEmpty || !blockingFlags.isEmpty }
    var waitingSince: Date? { tools.isEmpty && foregroundItems.isEmpty ? waits.values.min() : nil }

    mutating func start(_ id: String, at: Date, waiting: Bool) {
        if waiting {
            if waits.count < 128, waits[id] == nil { waits[id] = at }
        } else if tools.count < 128, tools[id] == nil { tools[id] = at }
    }

    mutating func finish(_ id: String) {
        tools.removeValue(forKey: id)
        waits.removeValue(forKey: id)
        foregroundItems.remove(id)
    }
}

struct CodexGoalEvidence: Equatable, Sendable {
    enum Status: String, Sendable {
        case active, paused, blocked, usageLimited, budgetLimited, complete
        var pauseLabel: String? {
            switch self {
            case .paused: L10n.text("activity.goal_paused")
            case .blocked: L10n.text("activity.goal_blocked")
            case .usageLimited: L10n.text("activity.goal_usage_limit")
            case .budgetLimited: L10n.text("activity.goal_budget_limit")
            case .active, .complete: nil
            }
        }
    }
    let status: Status
    let createdAt: Double
    let updatedAt: Double
    let observedAt: Date
}
