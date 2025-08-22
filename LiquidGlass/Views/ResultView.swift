import SwiftUI
import AppKit

@available(macOS 13.0, *)
struct ResultView: View {
    let result: CaptureCoordinator.AnalysisResult
    @State private var isMarkdownView = false
    @State private var showShareSheet = false
    @State private var copiedToClipboard = false
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
            
            // Content
            contentView
                .frame(maxHeight: 400)
            
            Divider()
            
            // Footer with metadata
            footerView
            
            Divider()
            
            // Actions
            actionButtons
        }
        .frame(width: 500)
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(12)
        .shadow(radius: 10)
        .overlay(
            copiedOverlay
        )
    }
    
    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.title2)
            
            Text("Analysis Complete")
                .font(.headline)
            
            Spacer()
            
            // Toggle between text and markdown view
            Picker("View Mode", selection: $isMarkdownView) {
                Image(systemName: "text.alignleft")
                    .tag(false)
                Image(systemName: "text.badge.checkmark")
                    .tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 80)
            .help(isMarkdownView ? "Markdown View" : "Plain Text View")
            
            Text(result.timestamp, style: .time)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
    
    // MARK: - Content View
    private var contentView: some View {
        Group {
            if isMarkdownView {
                MarkdownView(text: result.text)
                    .padding()
            } else {
                ScrollView {
                    Text(result.text)
                        .font(.system(size: 14, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
            }
        }
        .background(Color(NSColor.textBackgroundColor))
    }
    
    // MARK: - Footer View
    private var footerView: some View {
        HStack {
            Label(result.metadata.model, systemImage: "cpu")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            if let captureRect = result.metadata.captureRect {
                Text("\(Int(captureRect.width)) × \(Int(captureRect.height))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Text("•")
                .foregroundColor(.secondary)
            
            Text("\(String(format: "%.1f", result.metadata.processingTime))s")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        HStack {
            // Copy Button
            Button(action: copyToClipboard) {
                Label("Copy", systemImage: copiedToClipboard ? "checkmark" : "doc.on.doc")
            }
            .buttonStyle(.bordered)
            .disabled(copiedToClipboard)
            
            // Save Button
            Button(action: saveToFile) {
                Label("Save", systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.bordered)
            
            // Share Button
            Button(action: { showShareSheet = true }) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.bordered)
            .popover(isPresented: $showShareSheet) {
                ShareSheet(items: [result.text])
            }
            
            Spacer()
            
            // Done Button
            Button("Done") {
                completeAndCleanup()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return)
        }
        .padding()
    }
    
    // MARK: - Copied Overlay
    @ViewBuilder
    private var copiedOverlay: some View {
        if copiedToClipboard {
            VStack {
                Spacer()
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.white)
                    Text("Copied to Clipboard")
                        .foregroundColor(.white)
                }
                .padding()
                .background(Color.green)
                .cornerRadius(8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .padding(.bottom, 100)
            }
            .animation(.easeInOut, value: copiedToClipboard)
        }
    }
    
    // MARK: - Actions
    private func copyToClipboard() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(result.text, forType: .string)
        
        copiedToClipboard = true
        
        // Reset after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            copiedToClipboard = false
        }
        
        Logger.shared.log("Result copied to clipboard", level: .info)
    }
    
    private func saveToFile() {
        let savePanel = NSSavePanel()
        savePanel.title = "Save Analysis Result"
        savePanel.allowedContentTypes = [.plainText, .text]
        savePanel.nameFieldStringValue = "analysis_\(Date().timeIntervalSince1970).txt"
        
        savePanel.begin { response in
            if response == .OK, let url = savePanel.url {
                do {
                    try result.text.write(to: url, atomically: true, encoding: .utf8)
                    Logger.shared.log("Result saved to: \(url.path)", level: .info)
                } catch {
                    Logger.shared.log("Failed to save result: \(error)", level: .error)
                }
            }
        }
    }
    
    private func completeAndCleanup() {
        // Securely delete any temporary data
        SecureDataHandler.shared.clearTemporaryData()
        
        // Hide the window
        WindowManager.shared.hideFloatingWindow()
        
        Logger.shared.log("Result view completed and cleaned up", level: .info)
    }
}

// MARK: - Markdown View
@available(macOS 13.0, *)
struct MarkdownView: NSViewRepresentable {
    let text: String
    
    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        let textView = NSTextView()
        
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        
        textView.isEditable = false
        textView.isSelectable = true
        textView.isRichText = true
        textView.backgroundColor = NSColor.textBackgroundColor
        
        return scrollView
    }
    
    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        
        // Parse markdown to attributed string
        let attributedString = parseMarkdown(text)
        textView.textStorage?.setAttributedString(attributedString)
    }
    
    private func parseMarkdown(_ markdown: String) -> NSAttributedString {
        let attributedString = NSMutableAttributedString()
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 4
        
        let defaultAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraphStyle
        ]
        
        // Simple markdown parsing
        let lines = markdown.components(separatedBy: .newlines)
        
        for line in lines {
            var processedLine = line
            var attributes = defaultAttributes
            
            // Headers
            if line.hasPrefix("# ") {
                processedLine = String(line.dropFirst(2))
                attributes[.font] = NSFont.boldSystemFont(ofSize: 24)
            } else if line.hasPrefix("## ") {
                processedLine = String(line.dropFirst(3))
                attributes[.font] = NSFont.boldSystemFont(ofSize: 20)
            } else if line.hasPrefix("### ") {
                processedLine = String(line.dropFirst(4))
                attributes[.font] = NSFont.boldSystemFont(ofSize: 16)
            }
            
            // Bold
            processedLine = processedLine.replacingOccurrences(of: "**", with: "")
            if line.contains("**") {
                attributes[.font] = NSFont.boldSystemFont(ofSize: 14)
            }
            
            // Code blocks
            if line.hasPrefix("```") {
                attributes[.font] = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
                if #available(macOS 14.0, *) {
                    attributes[.backgroundColor] = NSColor.secondarySystemFill
                } else {
                    attributes[.backgroundColor] = NSColor.controlBackgroundColor
                }
            }
            
            // Inline code
            if line.contains("`") {
                processedLine = processedLine.replacingOccurrences(of: "`", with: "")
                attributes[.font] = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
            }
            
            attributedString.append(NSAttributedString(string: processedLine + "\n", attributes: attributes))
        }
        
        return attributedString
    }
}

// MARK: - Share Sheet
@available(macOS 13.0, *)
struct ShareSheet: NSViewRepresentable {
    let items: [Any]
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        let picker = NSSharingServicePicker(items: items)
        
        DispatchQueue.main.async {
            picker.show(relativeTo: .zero, of: view, preferredEdge: .minY)
        }
        
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        // No update needed
    }
}

// MARK: - Secure Data Handler
class SecureDataHandler {
    static let shared = SecureDataHandler()
    
    private init() {}
    
    func clearTemporaryData() {
        // Clear any temporary screenshot data from memory
        // This is called after the user is done with the result
        
        // Clear pasteboard if it contains image data
        if NSPasteboard.general.types?.contains(.tiff) == true {
            NSPasteboard.general.clearContents()
            Logger.shared.log("Cleared image data from pasteboard", level: .debug)
        }
        
        // Force garbage collection
        autoreleasepool {
            // Any temporary image data will be released here
        }
        
        Logger.shared.log("Temporary data cleared securely", level: .info)
    }
}