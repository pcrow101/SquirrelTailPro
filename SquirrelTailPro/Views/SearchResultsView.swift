import SwiftUI

private struct RowWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct SearchResultsView: View {
    let results: [SearchResult]
    let fontSize: CGFloat
    let highlightColor: (String) -> Color?
    let onSelectResult: (Int) -> Void

    @State private var contentWidth: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            ScrollView([.horizontal, .vertical]) {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(results) { result in
                        Button {
                            onSelectResult(result.lineNumber)
                        } label: {
                            HStack(spacing: 0) {
                                Text(String(format: "%5d:", result.lineNumber))
                                    .font(.system(size: fontSize, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .padding(.trailing, 4)

                                Text(result.text)
                                    .font(.system(size: fontSize, design: .monospaced))
                                    .foregroundStyle(.primary)
                            }
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.vertical, 1)
                            .padding(.horizontal, 4)
                            .background(highlightColor(result.text) ?? .clear)
                            .background(GeometryReader { rowGeo in
                                Color.clear.preference(key: RowWidthKey.self, value: rowGeo.size.width)
                            })
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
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
    }
}
