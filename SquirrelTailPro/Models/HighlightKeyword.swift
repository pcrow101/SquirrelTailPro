import SwiftUI

struct HighlightKeyword: Identifiable, Codable, Equatable {
    var id = UUID()
    var keyword: String
    var color: String // Hex color string e.g. "#FF0000"

    var swiftUIColor: Color {
        Color(hex: color) ?? .white
    }

    enum CodingKeys: String, CodingKey {
        case keyword, color
    }

    init(keyword: String = "", color: String = "#FFFFFF") {
        self.keyword = keyword
        self.color = color
    }

    static let defaults: [HighlightKeyword] = [
        HighlightKeyword(keyword: "FATAL", color: "#9B59B6"),
        HighlightKeyword(keyword: "ERROR", color: "#FF3B30"),
        HighlightKeyword(keyword: "TST_STEP", color: "#007AFF"),
        HighlightKeyword(keyword: "FAIL", color: "#E74C3C"),
    ]

    init(from decoder: Decoder) throws {
        // Decode from the Python format: [keyword, color]
        var container = try decoder.unkeyedContainer()
        keyword = try container.decode(String.self)
        color = try container.decode(String.self)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(keyword)
        try container.encode(color)
    }
}

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")

        guard hexSanitized.count == 6,
              let hexNumber = UInt64(hexSanitized, radix: 16) else {
            return nil
        }

        let r = Double((hexNumber & 0xFF0000) >> 16) / 255.0
        let g = Double((hexNumber & 0x00FF00) >> 8) / 255.0
        let b = Double(hexNumber & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }

    func toHex() -> String {
        guard let components = NSColor(self).usingColorSpace(.sRGB) else { return "#FFFFFF" }
        let r = Int(components.redComponent * 255)
        let g = Int(components.greenComponent * 255)
        let b = Int(components.blueComponent * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
