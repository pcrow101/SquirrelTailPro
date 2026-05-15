import SwiftUI

struct SearchResultsView: View {
    let results: [SearchResult]
    let fontSize: CGFloat
    let onSelectResult: (Int) -> Void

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
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(minWidth: geometry.size.width, minHeight: geometry.size.height, alignment: .topLeading)
                .padding(.vertical, 4)
            }
            .scrollIndicators(.visible)
        }
    }
}
