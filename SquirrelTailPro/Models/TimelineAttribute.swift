import SwiftUI

struct TimelineAttribute: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var pattern: String
    var colorHex: String
    var icon: String
    var isEnabled: Bool

    var swiftUIColor: Color { Color(hex: colorHex) ?? .gray }

    enum CodingKeys: String, CodingKey {
        case id, name, pattern, colorHex, icon, isEnabled
    }

    static let defaults: [TimelineAttribute] = [
        TimelineAttribute(name: "FATAL", pattern: #"FATAL|CRITICAL|EMERGENCY"#, colorHex: "#9B59B6", icon: "xmark.octagon.fill",          isEnabled: true),
        TimelineAttribute(name: "ERROR", pattern: #"ERROR|ERR|SEVERE|EXCEPTION"#, colorHex: "#FF3B30", icon: "exclamationmark.circle.fill", isEnabled: true),
        TimelineAttribute(name: "FAIL",  pattern: #"FAIL|FAILURE|FAILED"#,      colorHex: "#E74C3C", icon: "xmark.circle.fill",            isEnabled: true),
        TimelineAttribute(name: "PASS",  pattern: #"PASS|PASSED|SUCCESS|SUCCEEDED"#, colorHex: "#34C759", icon: "checkmark.circle.fill",  isEnabled: true),
        TimelineAttribute(name: "WARN",  pattern: #"WARN|WARNING"#,             colorHex: "#FF9500", icon: "exclamationmark.triangle.fill", isEnabled: true),
        TimelineAttribute(name: "INFO",  pattern: #"INFO|NOTICE"#,              colorHex: "#007AFF", icon: "info.circle.fill",              isEnabled: true),
        TimelineAttribute(name: "DEBUG", pattern: #"DEBUG|TRACE|VERBOSE"#,      colorHex: "#8E8E93", icon: "ant.fill",                      isEnabled: true),
    ]
}
