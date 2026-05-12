import SwiftUI

struct SearchKeywordsSheet: View {
    @Binding var keywords: [String]
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text: String = ""

    var body: some View {
        VStack(spacing: 0) {
            Text("Search Keyword List")
                .font(.title2.bold())
                .padding()

            Text("Enter one keyword per line. These appear in the search keyword picker.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            TextEditor(text: $text)
                .font(.system(.body, design: .monospaced))
                .padding()
                .frame(minHeight: 260)

            Divider()

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") {
                    keywords = text.components(separatedBy: "\n").filter { !$0.isEmpty }
                    onSave()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()
        }
        .frame(width: 320, height: 440)
        .onAppear {
            text = keywords.joined(separator: "\n")
        }
    }
}
