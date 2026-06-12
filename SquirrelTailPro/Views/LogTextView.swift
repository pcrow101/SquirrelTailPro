import SwiftUI

private struct RowWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct LogTextView: View {
    let lines: [String]
    let fontSize: CGFloat
    let highlightColor: (String) -> Color?
    let scrollToLine: Int?

    @State private var contentWidth: CGFloat = 0

    var body: some View {
        ScrollViewReader { proxy in
            GeometryReader { geometry in
                ScrollView([.horizontal, .vertical]) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                            HStack(spacing: 0) {
                                Text(String(format: "%5d", index + 1))
                                    .font(.system(size: fontSize, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .frame(width: fontSize * 4.5, alignment: .trailing)
                                    .padding(.trailing, 8)

                                Text(line)
                                    .font(.system(size: fontSize, design: .monospaced))
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .padding(.vertical, 1)
                            .padding(.horizontal, 4)
                            .background(highlightColor(line) ?? .clear)
                            .background(GeometryReader { rowGeo in
                                Color.clear.preference(key: RowWidthKey.self, value: rowGeo.size.width)
                            })
                            .id(index + 1)
                        }
                    }
                    .frame(
                        minWidth: max(contentWidth, geometry.size.width),
                        minHeight: geometry.size.height,
                        alignment: .topLeading
                    )
                    .padding(.vertical, 4)
                }
                .scrollIndicators(.visible)
                .onPreferenceChange(RowWidthKey.self) { contentWidth = $0 }
            }
            .onChange(of: scrollToLine) { _, newValue in
                if let line = newValue {
                    proxy.scrollTo(line, anchor: .bottomLeading)
                }
            }
        }
    }
}
