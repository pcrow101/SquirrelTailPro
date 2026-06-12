import SwiftUI

struct HighlightKeywordsSheet: View {
    @Binding var keywords: [HighlightKeyword]
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text("Configure Keywords & Colours")
                .font(.title2.bold())
                .padding()

            // Header
            HStack(spacing: 8) {
                Spacer().frame(width: 20)
                Text("#").frame(width: 24)
                Text("Keyword").frame(minWidth: 160, alignment: .leading)
                Text("Colour").frame(width: 80)
                Spacer().frame(width: 28)
            }
            .font(.headline)
            .padding(.horizontal)
            .padding(.bottom, 4)

            Divider()

            ScrollView {
                VStack(spacing: 6) {
                    ForEach(Array(keywords.indices), id: \.self) { index in
                        KeywordRow(
                            index: index,
                            keyword: $keywords[index],
                            onDelete: { keywords.remove(at: index) },
                            onMoveUp: index > 0 ? { keywords.swapAt(index, index - 1) } : nil,
                            onMoveDown: index < keywords.count - 1 ? { keywords.swapAt(index, index + 1) } : nil
                        )
                    }
                }
                .padding()
            }

            Divider()

            HStack {
                Button("Add") {
                    keywords.append(HighlightKeyword())
                }

                Button("Restore Defaults") {
                    keywords = HighlightKeyword.defaults
                }
                .foregroundStyle(.secondary)

                Spacer()

                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button("Save") {
                    onSave()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .frame(width: 520, height: 540)
    }
}

struct KeywordRow: View {
    let index: Int
    @Binding var keyword: HighlightKeyword
    let onDelete: () -> Void
    let onMoveUp: (() -> Void)?
    let onMoveDown: (() -> Void)?

    @State private var pickerColor: Color = .white

    var body: some View {
        HStack(spacing: 8) {
            // Move up/down buttons
            VStack(spacing: 0) {
                Button { onMoveUp?() } label: {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 9, weight: .bold))
                }
                .buttonStyle(.borderless)
                .disabled(onMoveUp == nil)
                .opacity(onMoveUp == nil ? 0.3 : 1.0)

                Button { onMoveDown?() } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                }
                .buttonStyle(.borderless)
                .disabled(onMoveDown == nil)
                .opacity(onMoveDown == nil ? 0.3 : 1.0)
            }
            .frame(width: 20)

            Text("\(index + 1)")
                .frame(width: 24)
                .foregroundStyle(.secondary)

            TextField("Keyword", text: $keyword.keyword)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))
                .frame(minWidth: 160)

            ColorPicker("", selection: $pickerColor, supportsOpacity: false)
                .labelsHidden()
                .frame(width: 36)
                .onChange(of: pickerColor) { _, newColor in
                    keyword.color = newColor.toHex()
                }

            Text(keyword.color)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 70)

            Button(role: .destructive) { onDelete() } label: {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.borderless)
            .frame(width: 24)
        }
        .onAppear {
            pickerColor = keyword.swiftUIColor
        }
    }
}
