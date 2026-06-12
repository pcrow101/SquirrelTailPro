import SwiftUI

struct TimelineAttributesSheet: View {
    @Binding var attributes: [TimelineAttribute]
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text("Timeline Attributes")
                .font(.title2.bold())
                .padding()

            // Header row
            HStack(spacing: 8) {
                Spacer().frame(width: 20)
                Text("On").frame(width: 28)
                Text("Name").frame(width: 90, alignment: .leading)
                Text("Pattern (regex, | separated)").frame(minWidth: 180, alignment: .leading)
                Text("Colour").frame(width: 50)
                Text("Icon").frame(width: 130, alignment: .leading)
                Spacer().frame(width: 28)
            }
            .font(.caption.bold())
            .foregroundStyle(.secondary)
            .padding(.horizontal)

            Divider()

            ScrollView {
                VStack(spacing: 4) {
                    ForEach(Array(attributes.indices), id: \.self) { index in
                        TimelineAttributeRow(
                            attribute: $attributes[index],
                            onDelete: { attributes.remove(at: index) },
                            onMoveUp: index > 0 ? { attributes.swapAt(index, index - 1) } : nil,
                            onMoveDown: index < attributes.count - 1 ? { attributes.swapAt(index, index + 1) } : nil
                        )
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

            Divider()

            HStack {
                Button("Add") {
                    attributes.append(TimelineAttribute(
                        name: "NEW",
                        pattern: "NEW",
                        colorHex: "#FFFFFF",
                        icon: "circle.fill",
                        isEnabled: true
                    ))
                }

                Button("Restore Defaults") {
                    attributes = TimelineAttribute.defaults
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
        .frame(minWidth: 620, minHeight: 480)
    }
}

struct TimelineAttributeRow: View {
    @Binding var attribute: TimelineAttribute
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

            Toggle("", isOn: $attribute.isEnabled)
                .labelsHidden()
                .frame(width: 28)

            TextField("Name", text: $attribute.name)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))
                .frame(width: 90)

            TextField("Pattern", text: $attribute.pattern)
                .textFieldStyle(.roundedBorder)
                .font(.system(.caption, design: .monospaced))
                .frame(minWidth: 180)

            ColorPicker("", selection: $pickerColor, supportsOpacity: false)
                .labelsHidden()
                .frame(width: 36)
                .onChange(of: pickerColor) { _, newColor in
                    attribute.colorHex = newColor.toHex()
                }

            TextField("SF Symbol", text: $attribute.icon)
                .textFieldStyle(.roundedBorder)
                .font(.system(.caption, design: .monospaced))
                .frame(width: 130)

            // Live icon preview
            Image(systemName: attribute.icon.isEmpty ? "circle.fill" : attribute.icon)
                .foregroundStyle(attribute.swiftUIColor)
                .frame(width: 16)

            Button(role: .destructive) { onDelete() } label: {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.borderless)
            .frame(width: 24)
        }
        .padding(.vertical, 2)
        .onAppear {
            pickerColor = attribute.swiftUIColor
        }
    }
}
