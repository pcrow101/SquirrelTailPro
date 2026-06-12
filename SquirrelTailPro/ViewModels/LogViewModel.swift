import SwiftUI
import UniformTypeIdentifiers

struct SearchResult: Identifiable {
    let id = UUID()
    let lineNumber: Int
    let text: String
}

@MainActor
@Observable
class LogViewModel {
    var logLines: [String] = []
    var searchResults: [SearchResult] = []
    var searchText: String = ""
    var ignoreCase: Bool = false
    var statusMessage: String = "Status: Ready"
    var logFontSize: CGFloat = 12
    var searchFontSize: CGFloat = 12
    var highlightingEnabled: Bool = true
    var highlightKeywords: [HighlightKeyword] = []
    var searchKeywords: [String] = []
    var currentFileName: String? = nil
    var isLoading: Bool = false
    var selectedSearchResultLine: Int? = nil
    var scrollToLine: Int? = nil

    // MARK: - Tailing
    var isTailing: Bool = false {
        didSet {
            if isTailing {
                startTailing()
            } else {
                stopTailing()
            }
        }
    }
    var autoScrollToBottom: Bool = true

    private var currentFileURL: URL? = nil
    private var fileOffset: UInt64 = 0
    private var fileSource: DispatchSourceFileSystemObject? = nil
    private var fileDescriptor: Int32 = -1

    private let keywordsFileURL: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("SquirrelTailPro", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("keywordsToHighlight.json")
    }()

    private let searchKeywordsFileURL: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("SquirrelTailPro", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("search_keywords.txt")
    }()

    private let timelineAttributesFileURL: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("SquirrelTailPro", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("timeline_attributes.json")
    }()

    var timelineAttributes: [TimelineAttribute] = []

    init() {
        loadHighlightKeywords()
        loadSearchKeywords()
        loadTimelineAttributes()
    }

    var windowTitle: String {
        return currentFileName ?? "Untitled"
    }

    // MARK: - File Loading

    func openFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.plainText, .log, .xml, .json, .data]

        guard panel.runModal() == .OK, let url = panel.url else { return }
        loadFile(url: url)
    }

    func loadFile(url: URL) {
        stopTailing()
        isLoading = true
        statusMessage = "Status: Loading..."
        searchResults = []
        currentFileURL = url

        Task {
            do {
                let data = try Data(contentsOf: url)
                let content = String(data: data, encoding: .utf8)
                    ?? String(data: data, encoding: .isoLatin1)
                    ?? ""
                let lines = content.components(separatedBy: "\n")
                self.logLines = lines
                self.fileOffset = UInt64(data.count)
                self.currentFileName = url.lastPathComponent
                self.statusMessage = "Status: OK — \(lines.count) lines loaded"
                self.isLoading = false
            } catch {
                self.statusMessage = "Status: Error — \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }

    // MARK: - Tailing

    private func startTailing() {
        guard let url = currentFileURL else {
            isTailing = false
            return
        }
        let fd = open(url.path, O_RDONLY | O_NONBLOCK)
        guard fd >= 0 else {
            statusMessage = "Status: Cannot watch file"
            isTailing = false
            return
        }
        fileDescriptor = fd

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: .write,
            queue: DispatchQueue.global(qos: .utility)
        )
        source.setEventHandler { [weak self] in
            self?.readNewContent()
        }
        source.setCancelHandler { [weak self] in
            if let fd = self?.fileDescriptor, fd >= 0 {
                close(fd)
                self?.fileDescriptor = -1
            }
        }
        source.resume()
        fileSource = source
        statusMessage = "Status: Tailing — \(logLines.count) lines"
    }

    private func stopTailing() {
        fileSource?.cancel()
        fileSource = nil
    }

    private func readNewContent() {
        guard let url = currentFileURL else { return }
        guard let fileHandle = try? FileHandle(forReadingFrom: url) else { return }
        defer { try? fileHandle.close() }

        let currentSize = (try? fileHandle.seekToEnd()) ?? 0

        // File was truncated/rotated — reload from the beginning
        if currentSize < fileOffset {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.fileOffset = 0
                self.logLines = []
                self.readNewContent()
            }
            return
        }

        guard currentSize > fileOffset else { return }

        try? fileHandle.seek(toOffset: fileOffset)
        let newData = fileHandle.readDataToEndOfFile()
        fileOffset = currentSize

        guard !newData.isEmpty else { return }

        let newText = String(data: newData, encoding: .utf8)
            ?? String(data: newData, encoding: .isoLatin1)
            ?? ""

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            // The last existing line may be incomplete — merge with new data
            let combined = (self.logLines.last ?? "") + newText
            if !self.logLines.isEmpty { self.logLines.removeLast() }

            let newLines = combined.components(separatedBy: "\n")
            self.logLines.append(contentsOf: newLines)
            self.statusMessage = "Status: Tailing — \(self.logLines.count) lines"

            // Keep search results up to date while tailing
            if !self.searchText.isEmpty {
                self.performSearch()
            }

            if self.autoScrollToBottom {
                let lastLine = self.logLines.count
                self.scrollToLine = nil
                Task { @MainActor in
                    self.scrollToLine = lastLine
                }
            }
        }
    }

    // MARK: - Search

    func performSearch() {
        let pattern = searchText
        guard !pattern.isEmpty else {
            searchResults = []
            if !isTailing { statusMessage = "Status: OK" }
            return
        }

        if !isTailing { statusMessage = "Status: Searching..." }

        do {
            var options: NSRegularExpression.Options = []
            if ignoreCase { options.insert(.caseInsensitive) }
            let regex = try NSRegularExpression(pattern: pattern, options: options)

            var results: [SearchResult] = []
            for (index, line) in logLines.enumerated() {
                let range = NSRange(line.startIndex..., in: line)
                if regex.firstMatch(in: line, range: range) != nil {
                    results.append(SearchResult(lineNumber: index + 1, text: line))
                }
            }
            searchResults = results
            if !isTailing {
                statusMessage = "Status: OK — \(results.count) matches found"
            }
        } catch {
            if !isTailing { statusMessage = "Status: Invalid regex pattern" }
        }
    }

    func navigateToLine(_ lineNumber: Int) {
        selectedSearchResultLine = lineNumber
        // Reset to nil first so onChange fires even when tapping the same line again
        scrollToLine = nil
        Task { @MainActor in
            scrollToLine = lineNumber
        }
    }

    // MARK: - Font Size

    func increaseLogFont() { logFontSize = min(logFontSize + 1, 24) }
    func decreaseLogFont() { logFontSize = max(logFontSize - 1, 8) }
    func increaseSearchFont() { searchFontSize = min(searchFontSize + 1, 24) }
    func decreaseSearchFont() { searchFontSize = max(searchFontSize - 1, 8) }

    // MARK: - Highlighting

    func highlightColor(for line: String) -> Color? {
        guard highlightingEnabled else { return nil }
        // Check keywords in reverse priority order (last match wins, highest priority)
        for keyword in highlightKeywords.reversed() {
            guard !keyword.keyword.isEmpty else { continue }
            if let regex = try? NSRegularExpression(pattern: keyword.keyword),
               regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil {
                return keyword.swiftUIColor
            }
        }
        return nil
    }

    // MARK: - Keyword Persistence

    func loadHighlightKeywords() {
        if let data = try? Data(contentsOf: keywordsFileURL),
           let keywords = try? JSONDecoder().decode([HighlightKeyword].self, from: data) {
            highlightKeywords = keywords
        } else {
            // Default 12 empty slots
            highlightKeywords = (0..<12).map { _ in HighlightKeyword() }
        }
    }

    func saveHighlightKeywords() {
        if let data = try? JSONEncoder().encode(highlightKeywords) {
            try? data.write(to: keywordsFileURL)
        }
    }

    func loadSearchKeywords() {
        if let content = try? String(contentsOf: searchKeywordsFileURL, encoding: .utf8) {
            searchKeywords = content.components(separatedBy: "\n").filter { !$0.isEmpty }
        } else {
            searchKeywords = ["ERROR", "FATAL", "WARN", "DEBUG", "INFO"]
        }
    }

    func saveSearchKeywords() {
        let content = searchKeywords.joined(separator: "\n")
        try? content.write(to: searchKeywordsFileURL, atomically: true, encoding: .utf8)
    }

    func appendSearchKeyword(_ keyword: String) {
        if searchText.isEmpty {
            searchText = keyword
        } else {
            searchText += "|\(keyword)"
        }
    }

    // MARK: - Timeline Attribute Persistence

    func loadTimelineAttributes() {
        if let data = try? Data(contentsOf: timelineAttributesFileURL),
           let attrs = try? JSONDecoder().decode([TimelineAttribute].self, from: data) {
            timelineAttributes = attrs
        } else {
            timelineAttributes = TimelineAttribute.defaults
        }
    }

    func saveTimelineAttributes() {
        if let data = try? JSONEncoder().encode(timelineAttributes) {
            try? data.write(to: timelineAttributesFileURL)
        }
    }
}
