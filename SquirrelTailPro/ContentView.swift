//
//  ContentView.swift
//  SquirrelTailPro
//
//  Created by paul crow on 11/05/2026.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var viewModel = LogViewModel()
    @State private var showHighlightKeywords = false
    @State private var showSearchKeywords = false
    @State private var dragOver = false

    var body: some View {
        VSplitView {
            // MARK: - Top: Log File View
            VStack(spacing: 0) {
                if viewModel.logLines.isEmpty && !viewModel.isLoading {
                    ContentUnavailableView {
                        Label("No Log File Open", systemImage: "doc.text")
                    } description: {
                        Text("Open a log file or drag and drop one here.")
                    } actions: {
                        Button("Open File…") { viewModel.openFile() }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if viewModel.isLoading {
                    ProgressView("Loading…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    LogTextView(
                        lines: viewModel.logLines,
                        fontSize: viewModel.logFontSize,
                        highlightColor: { viewModel.highlightColor(for: $0) },
                        scrollToLine: viewModel.scrollToLine
                    )
                }
            }
            .frame(minHeight: 200)
            .overlay {
                if dragOver {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.accentColor, lineWidth: 3)
                        .background(Color.accentColor.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(4)
                }
            }

            // MARK: - Bottom: Search Panel
            VStack(spacing: 0) {
                // Search bar
                HStack(spacing: 8) {
                    Button("Search") {
                        viewModel.performSearch()
                    }
                    .disabled(viewModel.logLines.isEmpty)

                    TextField("Regex pattern…", text: $viewModel.searchText)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.body, design: .monospaced))
                        .onSubmit { viewModel.performSearch() }

                    Toggle("Ignore Case", isOn: $viewModel.ignoreCase)
                        .toggleStyle(.checkbox)
                        .fixedSize()

                    // Search keywords picker
                    Menu {
                        ForEach(viewModel.searchKeywords, id: \.self) { keyword in
                            Button(keyword) {
                                viewModel.appendSearchKeyword(keyword)
                            }
                        }
                        if viewModel.searchKeywords.isEmpty {
                            Text("No keywords configured")
                        }
                    } label: {
                        Label("Keywords", systemImage: "text.magnifyingglass")
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()

                    // Search results font size
                    Button { viewModel.increaseSearchFont() } label: {
                        Image(systemName: "plus.magnifyingglass")
                    }
                    .buttonStyle(.borderless)
                    .help("Increase search font size")

                    Button { viewModel.decreaseSearchFont() } label: {
                        Image(systemName: "minus.magnifyingglass")
                    }
                    .buttonStyle(.borderless)
                    .help("Decrease search font size")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)

                Divider()

                // Search results
                if viewModel.searchResults.isEmpty {
                    Text("No search results")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    SearchResultsView(
                        results: viewModel.searchResults,
                        fontSize: viewModel.searchFontSize,
                        onSelectResult: { lineNumber in
                            viewModel.navigateToLine(lineNumber)
                        }
                    )
                }
            }
            .frame(minHeight: 150)
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { viewModel.openFile() } label: {
                    Label("Open", systemImage: "doc.badge.plus")
                }
                .help("Open log file")

                Divider()

                Button {
                    viewModel.isTailing.toggle()
                } label: {
                    Label("Tail", systemImage: "arrow.trianglehead.2.clockwise")
                }
                .help(viewModel.isTailing ? "Stop following file changes" : "Follow file changes live")
                .symbolVariant(viewModel.isTailing ? .fill : .none)
                .foregroundStyle(viewModel.isTailing ? Color.green : Color.primary)
                .disabled(viewModel.logLines.isEmpty && !viewModel.isLoading)

                if viewModel.isTailing {
                    Toggle("Auto-scroll", isOn: $viewModel.autoScrollToBottom)
                        .toggleStyle(.checkbox)
                        .help("Automatically scroll to new lines")
                }

                Divider()

                Button {
                    viewModel.highlightingEnabled.toggle()
                } label: {
                    Label("Highlight",
                          systemImage: viewModel.highlightingEnabled
                          ? "highlighter"
                          : "highlighter")
                }
                .help(viewModel.highlightingEnabled ? "Disable highlighting" : "Enable highlighting")
                .symbolVariant(viewModel.highlightingEnabled ? .fill : .none)

                Button { showHighlightKeywords = true } label: {
                    Label("Colours", systemImage: "paintpalette")
                }
                .help("Configure highlight keywords and colours")

                Button { showSearchKeywords = true } label: {
                    Label("Search Keywords", systemImage: "list.bullet.rectangle")
                }
                .help("Configure search keywords list")

                Divider()

                Button { viewModel.increaseLogFont() } label: {
                    Label("Bigger", systemImage: "plus.magnifyingglass")
                }
                .help("Increase log font size")

                Button { viewModel.decreaseLogFont() } label: {
                    Label("Smaller", systemImage: "minus.magnifyingglass")
                }
                .help("Decrease log font size")
            }
        }
        .navigationTitle(viewModel.windowTitle)
        .onAppear {
            // If another tab requested opening a specific file, load it now.
            if let url = PendingOpen.url {
                PendingOpen.url = nil
                viewModel.loadFile(url: url)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $dragOver) { providers in
            handleDrop(providers)
        }
        .sheet(isPresented: $showHighlightKeywords) {
            HighlightKeywordsSheet(keywords: $viewModel.highlightKeywords) {
                viewModel.saveHighlightKeywords()
            }
        }
        .sheet(isPresented: $showSearchKeywords) {
            SearchKeywordsSheet(keywords: $viewModel.searchKeywords) {
                viewModel.saveSearchKeywords()
            }
        }
        .overlay(alignment: .bottom) {
            // Status bar
            HStack {
                Text(viewModel.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if !viewModel.logLines.isEmpty {
                    Text("\(viewModel.logLines.count) lines")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(.bar)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
            DispatchQueue.main.async {
                // If a file is already open in this tab, open the dropped file in a new tab.
                // If this tab is empty, load it here directly.
                if viewModel.logLines.isEmpty && !viewModel.isLoading {
                    viewModel.loadFile(url: url)
                } else {
                    openFileInNewTab(url: url)
                }
            }
        }
        return true
    }

    private func openFileInNewTab(url: URL) {
        PendingOpen.url = url
        let hostingController = NSHostingController(
            rootView: ContentView().frame(minWidth: 800, minHeight: 500)
        )
        let newWindow = NSWindow(contentViewController: hostingController)
        newWindow.minSize = NSSize(width: 800, height: 500)
        newWindow.setContentSize(NSSize(width: 1300, height: 700))
        newWindow.title = url.lastPathComponent
        if let currentWindow = NSApp.keyWindow {
            currentWindow.addTabbedWindow(newWindow, ordered: .above)
        } else {
            newWindow.makeKeyAndOrderFront(nil)
        }
        newWindow.makeKeyAndOrderFront(nil)
    }
}

#Preview {
    ContentView()
}
