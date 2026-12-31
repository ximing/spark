//
//  FloatingTranslationWindow.swift
//  spark
//
//  Created by Claude on 2026/3/16.
//

import SwiftUI
import AppKit
import os.log

/// Main history page shown on app launch.
struct FloatingTranslationView: View {
    @EnvironmentObject var appState: AppState
    let onOpenSettings: () -> Void

    @State private var showCopySuccess = false
    @State private var copiedItemId: UUID?

    init(onOpenSettings: @escaping () -> Void = {}) {
        self.onOpenSettings = onOpenSettings
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header with logo/loading and action buttons
            header
                .padding(.horizontal)
                .padding(.vertical, 8)

            Divider()

            // History content - takes all available space
            historyContent
                .padding(.horizontal)
                .padding(.top, 8)

            // Footer with item count
            if !appState.historyItems.isEmpty {
                Divider()
                    .padding(.top, 8)

                HStack {
                    Spacer()
                    Text("\(appState.historyItems.count) items")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.vertical, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var header: some View {
        HStack(spacing: 10) {
            // Logo or Loading indicator
            if appState.isTranslating {
                DotsLoadingIndicator()
            } else {
                Image(systemName: "sparkles")
                    .foregroundColor(.green)
                    .font(.system(size: 16))
            }

            Spacer()

            // Shortcut trigger feedback indicator
            if appState.showShortcutFeedback {
                HStack(spacing: 3) {
                    Image(systemName: "keyboard.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                    Text("Shortcut")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                .transition(.scale.combined(with: .opacity))
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: appState.showShortcutFeedback)
            }

            // Copy success indicator
            if showCopySuccess {
                HStack(spacing: 3) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundColor(.green)
                    Text("Copied")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                .transition(.opacity)
            }

            // Clear History Button
            Button(action: {
                appState.clearHistory()
            }) {
                Image(systemName: "trash")
                    .foregroundColor(.secondary)
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .help("Clear History")
            .disabled(appState.historyItems.isEmpty)

            // Settings Button
            Button(action: onOpenSettings) {
                Image(systemName: "gearshape.fill")
                    .foregroundColor(.secondary)
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
    }

    @ViewBuilder
    private var historyContent: some View {
        if appState.historyItems.isEmpty {
            // Empty state
            VStack(spacing: 12) {
                Spacer()
                Image(systemName: "text.magnifyingglass")
                    .font(.system(size: 48))
                    .foregroundColor(.secondary.opacity(0.3))
                Text("No translation history")
                    .font(.body)
                    .foregroundColor(.secondary)
                Text("Press keyboard shortcut to translate")
                    .font(.caption)
                    .foregroundColor(.secondary.opacity(0.7))
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            // History list - newest first
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(appState.historyItems) { item in
                            HistoryItemRow(
                                item: item,
                                isCopied: copiedItemId == item.id,
                                onCopy: {
                                    copyTranslation(item.translatedText, itemId: item.id)
                                }
                            )
                            .id(item.id)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onChange(of: appState.historyItems.count) { _, _ in
                    // Scroll to top when new item is added
                    if let firstId = appState.historyItems.first?.id {
                        withAnimation {
                            proxy.scrollTo(firstId, anchor: .top)
                        }
                    }
                }
            }
        }
    }

    /// Copy translation text to clipboard
    private func copyTranslation(_ text: String, itemId: UUID) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        copiedItemId = itemId
        withAnimation(.easeInOut(duration: 0.2)) {
            showCopySuccess = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeInOut(duration: 0.2)) {
                showCopySuccess = false
                copiedItemId = nil
            }
        }

        Logger.history.debug("Copied translation to clipboard: \(text, privacy: .private)")
    }
}

/// Single history item row
private struct HistoryItemRow: View {
    let item: HistoryItem
    let isCopied: Bool
    let onCopy: () -> Void

    @State private var isOriginalExpanded = false
    @State private var isTranslationExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Original text (Chinese)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    Text("原文:")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .frame(width: 30, alignment: .leading)
                    Text(item.originalText)
                        .font(.body)
                        .foregroundColor(.primary)
                        .lineLimit(isOriginalExpanded ? nil : 2)
                        .textSelection(.enabled)
                }

                if needsExpandButton(for: item.originalText, lineLimit: 2) {
                    Button(action: { isOriginalExpanded.toggle() }) {
                        HStack(spacing: 2) {
                            Text(isOriginalExpanded ? "收起" : "展开")
                                .font(.caption2)
                            Image(systemName: isOriginalExpanded ? "chevron.up" : "chevron.down")
                                .font(.caption2)
                        }
                        .foregroundColor(.green)
                        .padding(.leading, 30)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Translated text (English)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    Text("译文:")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .frame(width: 30, alignment: .leading)
                    Text(item.translatedText)
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(Color(red: 0.26, green: 0.72, blue: 0.51))
                        .lineLimit(isTranslationExpanded ? nil : 3)
                        .textSelection(.enabled)
                }

                if needsExpandButton(for: item.translatedText, lineLimit: 3) {
                    Button(action: { isTranslationExpanded.toggle() }) {
                        HStack(spacing: 2) {
                            Text(isTranslationExpanded ? "收起" : "展开")
                                .font(.caption2)
                            Image(systemName: isTranslationExpanded ? "chevron.up" : "chevron.down")
                                .font(.caption2)
                        }
                        .foregroundColor(.green)
                        .padding(.leading, 30)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Footer: timestamp and copy button
            HStack {
                Text(formattedTimestamp(item.timestamp))
                    .font(.caption2)
                    .foregroundColor(.secondary)

                Spacer()

                Button(action: onCopy) {
                    HStack(spacing: 2) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .font(.caption2)
                        Text(isCopied ? "Copied" : "Copy")
                            .font(.caption2)
                    }
                    .foregroundColor(.green)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }

    /// Check if text needs an expand button based on estimated line count
    private func needsExpandButton(for text: String, lineLimit: Int) -> Bool {
        // Rough estimation: average ~40 characters per line for body font
        let estimatedLines = text.count / 40
        return estimatedLines > lineLimit
    }

    /// Format timestamp as fixed date/time string
    private func formattedTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        let calendar = Calendar.current

        // Check if the date is today
        if calendar.isDateInToday(date) {
            formatter.dateFormat = "HH:mm:ss"
            return "Today \(formatter.string(from: date))"
        }
        // Check if the date is yesterday
        else if calendar.isDateInYesterday(date) {
            formatter.dateFormat = "HH:mm:ss"
            return "Yesterday \(formatter.string(from: date))"
        }
        // Otherwise show full date
        else {
            formatter.dateFormat = "MM-dd HH:mm:ss"
            return formatter.string(from: date)
        }
    }
}

// MARK: - Dots Loading Indicator

/// Custom loading indicator with cycling dots
private struct DotsLoadingIndicator: View {
    @State private var activeIndex = 0
    private let dotCount = 6
    private let timer = Timer.publish(every: 0.15, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<dotCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(index == activeIndex ? Color.green : Color.gray.opacity(0.3))
                    .frame(width: 4, height: 10)
                    .animation(.easeInOut(duration: 0.15), value: activeIndex)
            }
        }
        .onReceive(timer) { _ in
            activeIndex = (activeIndex + 1) % dotCount
        }
    }
}

#Preview("Empty State") {
    FloatingTranslationView()
        .environmentObject({
            let env = AppEnvironment.production()
            let state = AppState(environment: env)
            return state
        }())
        .frame(width: 400, height: 300)
}

#Preview("With History") {
    FloatingTranslationView()
        .environmentObject({
            let env = AppEnvironment.production()
            let state = AppState(environment: env)
            state.historyItems = [
                HistoryItem(
                    id: UUID(),
                    originalText: "你好，世界",
                    translatedText: "Hello, world",
                    timestamp: Date(),
                    modelName: "gpt-4"
                ),
                HistoryItem(
                    id: UUID(),
                    originalText: "今天天气真好",
                    translatedText: "The weather is nice today",
                    timestamp: Date().addingTimeInterval(-60),
                    modelName: "gpt-4"
                )
            ]
            return state
        }())
        .frame(width: 400, height: 300)
}
