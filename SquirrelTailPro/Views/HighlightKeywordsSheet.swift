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
            HStack {
                Text("#").frame(width: 24)
                Text("Keyword").frame(minWidth: 160, alignment: .leading)
                Text("Colour").frame(width: 80)
                Spacer().frame(width: 36)
            }
            .font(.headline)
            .padding(.horizontal)
            .padding(.bottom, 4)

            Divider()

            ScrollView {
                VStack(spacing: 6) {
                    ForEach(Array(keywords.indices), id: \.self) { index in
                        KeywordRow(index: index, keyword: $keywords[index])
                    }
                }
                .padding()
            }

            Divider()

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") {
                    onSave()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: 460, height: 540)
    }
}

struct KeywordRow: View {
    let index: Int
    @Binding var keyword: HighlightKeyword

    @State private var pickerColor: Color = .white

    var body: some View {
        HStack {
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
        }
        .onAppear {
            pickerColor = keyword.swiftUIColor
        }
    }
}
