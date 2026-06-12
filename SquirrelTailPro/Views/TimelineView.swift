import SwiftUI

struct TimelineEvent: Identifiable {
    let id = UUID()
    let lineNumber: Int
    let timestamp: String
    let attributeName: String
    let color: Color
    let icon: String
    let message: String
    let relativePosition: Double
    let yPosition: Double   // 0.0–1.0, derived from attribute index
}

struct TimelineView: View {
    let logLines: [String]
    let initialAttributes: [TimelineAttribute]
    let onNavigateToLine: (Int) -> Void
    let onSaveAttributes: ([TimelineAttribute]) -> Void

    @State private var attributes: [TimelineAttribute]
    @State private var events: [TimelineEvent] = []
    @State private var filterNames: Set<String> = []
    @State private var hoveredEvent: TimelineEvent? = nil
    @State private var selectedEvent: TimelineEvent? = nil
    @State private var zoomScale: CGFloat = 1.0
    @State private var panOffset: CGFloat = 0
    @State private var isDragging = false
    @State private var dragStart: CGFloat = 0
    @State private var showAttributesSheet = false

    init(logLines: [String],
         initialAttributes: [TimelineAttribute],
         onNavigateToLine: @escaping (Int) -> Void,
         onSaveAttributes: @escaping ([TimelineAttribute]) -> Void) {
        self.logLines = logLines
        self.initialAttributes = initialAttributes
        self.onNavigateToLine = onNavigateToLine
        self.onSaveAttributes = onSaveAttributes
        _attributes = State(initialValue: initialAttributes)
        _filterNames = State(initialValue: Set(initialAttributes.filter(\.isEnabled).map(\.name)))
    }

    var enabledAttributes: [TimelineAttribute] { attributes.filter(\.isEnabled) }

    /// Y position (0–1) for each enabled attribute, matching the parser formula.
    var attributeYPositions: [(TimelineAttribute, Double)] {
        let attrs = enabledAttributes
        let count = max(attrs.count, 1)
        return attrs.enumerated().map { idx, attr in
            (attr, Double(idx + 1) / Double(count + 1))
        }
    }

    var filteredEvents: [TimelineEvent] {
        events.filter { filterNames.contains($0.attributeName) }
    }

    func count(for name: String) -> Int { events.filter { $0.attributeName == name }.count }

    var body: some View {
        VStack(spacing: 0) {
            headerView
            Divider()
            filterBar
            Divider()

            GeometryReader { geometry in
                let chartWidth  = max(1, geometry.size.width - 80)
                let chartHeight = max(1, geometry.size.height - 60)

                ZStack(alignment: .topLeading) {
                    gridBackground(width: chartWidth, height: chartHeight)
                        .offset(x: 60, y: 30)

                    yAxisLabels(height: chartHeight)
                        .offset(y: 30)

                    eventDotsView(width: chartWidth, height: chartHeight)
                        .offset(x: 60, y: 30)

                    if let event = hoveredEvent ?? selectedEvent {
                        tooltipView(event: event, chartWidth: chartWidth, chartHeight: chartHeight)
                            .offset(x: 60, y: 30)
                    }

                    xAxisLabels(width: chartWidth)
                        .offset(x: 60, y: chartHeight + 35)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(MagnificationGesture().onChanged { value in
                    zoomScale = max(1.0, min(20.0, value))
                })
                .gesture(DragGesture()
                    .onChanged { value in
                        if !isDragging { isDragging = true; dragStart = panOffset }
                        let maxPan = chartWidth * (zoomScale - 1)
                        panOffset = max(-maxPan, min(0, dragStart + value.translation.width))
                    }
                    .onEnded { _ in isDragging = false }
                )
            }
            .padding(8)

            Divider()
            detailPanel
        }
        .onAppear { parseTimeline() }
        .sheet(isPresented: $showAttributesSheet) {
            TimelineAttributesSheet(attributes: $attributes) {
                onSaveAttributes(attributes)
                filterNames = Set(attributes.filter(\.isEnabled).map(\.name))
                parseTimeline()
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(spacing: 12) {
            Text("Event Timeline").font(.headline)

            Spacer()

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(enabledAttributes) { attr in
                        let c = count(for: attr.name)
                        if c > 0 {
                            HStack(spacing: 4) {
                                Circle().fill(attr.swiftUIColor).frame(width: 8, height: 8)
                                Text("\(attr.name): \(c)")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 400)

            Spacer()

            Text("\(filteredEvents.count) events")
                .font(.caption).foregroundStyle(.secondary)

            // Zoom controls
            HStack(spacing: 4) {
                Button { zoomScale = max(1.0, zoomScale - 0.5) } label: {
                    Image(systemName: "minus.magnifyingglass")
                }.buttonStyle(.borderless)

                Text("\(Int(zoomScale * 100))%").font(.caption).frame(width: 40)

                Button { zoomScale = min(20.0, zoomScale + 0.5) } label: {
                    Image(systemName: "plus.magnifyingglass")
                }.buttonStyle(.borderless)

                Button { zoomScale = 1.0; panOffset = 0 } label: {
                    Image(systemName: "arrow.counterclockwise")
                }.buttonStyle(.borderless).help("Reset zoom")
            }

            Divider().frame(height: 20)

            Button { showAttributesSheet = true } label: {
                Label("Attributes", systemImage: "slider.horizontal.3")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help("Edit timeline attributes")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                Text("Show:").font(.caption).foregroundStyle(.secondary)

                ForEach(enabledAttributes) { attr in
                    Toggle(isOn: Binding(
                        get: { filterNames.contains(attr.name) },
                        set: { isOn in
                            if isOn { filterNames.insert(attr.name) }
                            else { filterNames.remove(attr.name) }
                        }
                    )) {
                        HStack(spacing: 4) {
                            Circle().fill(attr.swiftUIColor).frame(width: 8, height: 8)
                            Text(attr.name).font(.caption)
                        }
                    }
                    .toggleStyle(.checkbox)
                }

                Spacer()
                Text("Pinch to zoom • Drag to pan")
                    .font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 6)
    }

    // MARK: - Grid

    private func gridBackground(width: CGFloat, height: CGFloat) -> some View {
        let yPositions = attributeYPositions.map(\.1)
        return Canvas { context, size in
            // Horizontal lane per attribute (always drawn)
            for yPos in yPositions {
                let y = height * yPos
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: width, y: y))
                context.stroke(path, with: .color(.primary.opacity(0.07)), lineWidth: 1)
            }
            // Vertical time markers
            for i in 0...10 {
                let x = width * CGFloat(i) / 10.0
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: height))
                context.stroke(path, with: .color(.primary.opacity(0.05)), lineWidth: 0.5)
            }
        }
        .frame(width: width, height: height)
    }

    // MARK: - Y Axis

    private func yAxisLabels(height: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            ForEach(attributeYPositions, id: \.0.id) { attr, yPos in
                HStack(spacing: 4) {
                    Image(systemName: attr.icon)
                        .font(.system(size: 10))
                        .foregroundStyle(attr.swiftUIColor)
                    Text(attr.name)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(attr.swiftUIColor)
                }
                .offset(y: height * yPos - 8)
            }
        }
        .frame(width: 70, alignment: .leading)
        .padding(.leading, 4)
    }

    // MARK: - X Axis

    private func xAxisLabels(width: CGFloat) -> some View {
        HStack {
            ForEach(0..<5, id: \.self) { i in
                let lineNum = Int(Double(logLines.count) * Double(i) / 4.0) + 1
                Text("L\(lineNum)").font(.system(size: 9, design: .monospaced)).foregroundStyle(.secondary)
                if i < 4 { Spacer() }
            }
        }
        .frame(width: width)
    }

    // MARK: - Event Dots

    private func eventDotsView(width: CGFloat, height: CGFloat) -> some View {
        Canvas { context, size in
            let scaledWidth = width * zoomScale
            for event in filteredEvents {
                let x = scaledWidth * event.relativePosition + panOffset
                let y = height * event.yPosition
                guard x >= -6 && x <= width + 6 else { continue }

                let highlighted = (hoveredEvent?.id == event.id) || (selectedEvent?.id == event.id)
                let radius: CGFloat = highlighted ? 6 : 4
                let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(event.color.opacity(highlighted ? 1.0 : 0.7)))

                if highlighted {
                    let outer = CGRect(x: x - radius - 2, y: y - radius - 2, width: (radius + 2) * 2, height: (radius + 2) * 2)
                    context.stroke(Path(ellipseIn: outer), with: .color(event.color), lineWidth: 1.5)
                }
            }
        }
        .frame(width: width, height: height)
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let loc): hoveredEvent = hitTest(at: loc, width: width, height: height)
            case .ended:           hoveredEvent = nil
            }
        }
        .onTapGesture { location in
            selectedEvent = hitTest(at: location, width: width, height: height)
        }
    }

    private func hitTest(at point: CGPoint, width: CGFloat, height: CGFloat) -> TimelineEvent? {
        let scaledWidth = width * zoomScale
        let threshold: CGFloat = 10
        for event in filteredEvents {
            let x = scaledWidth * event.relativePosition + panOffset
            let y = height * event.yPosition
            let dx = point.x - x, dy = point.y - y
            if dx * dx + dy * dy < threshold * threshold { return event }
        }
        return nil
    }

    // MARK: - Tooltip

    private func tooltipView(event: TimelineEvent, chartWidth: CGFloat, chartHeight: CGFloat) -> some View {
        let x = chartWidth * zoomScale * event.relativePosition + panOffset
        let y = chartHeight * event.yPosition

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: event.icon).foregroundStyle(event.color).font(.system(size: 12))
                Text(event.attributeName).font(.system(size: 11, weight: .bold)).foregroundStyle(event.color)
                Spacer()
                Text("Line \(event.lineNumber)").font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
            }
            if !event.timestamp.isEmpty {
                Text(event.timestamp).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
            }
            Text(event.message).font(.system(size: 10, design: .monospaced)).lineLimit(3).foregroundStyle(.primary)
        }
        .padding(8)
        .frame(width: 280, alignment: .leading)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        .offset(
            x: min(max(x - 140, 0), max(0, chartWidth - 280)),
            y: y > chartHeight * 0.5 ? y - 90 : y + 15
        )
    }

    // MARK: - Detail Panel

    private var detailPanel: some View {
        HStack(spacing: 12) {
            if let event = selectedEvent {
                Image(systemName: event.icon).foregroundStyle(event.color)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("Line \(event.lineNumber)").font(.system(size: 11, weight: .medium, design: .monospaced))
                        if !event.timestamp.isEmpty {
                            Text(event.timestamp).font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
                        }
                    }
                    Text(event.message).font(.system(size: 11, design: .monospaced)).lineLimit(1)
                }
                Spacer()
                Button("Go to Line") { onNavigateToLine(event.lineNumber) }
                    .buttonStyle(.borderedProminent).controlSize(.small)
            } else {
                Text("Click an event dot to see details • Click 'Go to Line' to navigate")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(height: 44)
        .background(.bar)
    }

    // MARK: - Parsing

    private func parseTimeline() {
        let totalLines = max(logLines.count, 1)
        let activeAttrs = attributes.filter(\.isEnabled)
        let count = max(activeAttrs.count, 1)

        // Pre-compile regexes
        let compiled: [(TimelineAttribute, NSRegularExpression, Double)] = activeAttrs.enumerated().compactMap { idx, attr in
            guard !attr.pattern.isEmpty,
                  let regex = try? NSRegularExpression(pattern: "\\b(\(attr.pattern))\\b", options: .caseInsensitive)
            else { return nil }
            let yPos = Double(idx + 1) / Double(count + 1)
            return (attr, regex, yPos)
        }

        let timestampPatterns: [NSRegularExpression] = [
            try! NSRegularExpression(pattern: #"(\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}:\d{2}[.,]?\d*Z?)"#),
            try! NSRegularExpression(pattern: #"(\[\d{2}/\w+/\d{4}:\d{2}:\d{2}:\d{2}[^\]]*\])"#),
            try! NSRegularExpression(pattern: #"(\d{2}:\d{2}:\d{2}[.,]\d+)"#),
            try! NSRegularExpression(pattern: #"(\w{3}\s+\d{1,2}\s+\d{2}:\d{2}:\d{2})"#),
        ]

        var parsed: [TimelineEvent] = []

        for (index, line) in logLines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            let nsLine = line as NSString
            let fullRange = NSRange(location: 0, length: nsLine.length)

            // Match ALL applicable attributes (a line can appear on multiple lanes)
            let matches = compiled.filter { _, regex, _ in
                regex.firstMatch(in: line, range: fullRange) != nil
            }
            guard !matches.isEmpty else { continue }

            // Extract timestamp
            var timestamp = ""
            for pattern in timestampPatterns {
                if let match = pattern.firstMatch(in: line, range: fullRange) {
                    timestamp = nsLine.substring(with: match.range(at: 1)); break
                }
            }

            var message = trimmed
            if !timestamp.isEmpty {
                message = message.replacingOccurrences(of: timestamp, with: "").trimmingCharacters(in: .whitespaces)
            }
            if message.hasPrefix("-") || message.hasPrefix("|") || message.hasPrefix(":") {
                message = String(message.dropFirst()).trimmingCharacters(in: .whitespaces)
            }

            for (attr, _, yPos) in matches {
                parsed.append(TimelineEvent(
                    lineNumber: index + 1,
                    timestamp: timestamp,
                    attributeName: attr.name,
                    color: attr.swiftUIColor,
                    icon: attr.icon,
                    message: message,
                    relativePosition: Double(index) / Double(totalLines),
                    yPosition: yPos
                ))
            }
        }

        events = parsed
    }
}
