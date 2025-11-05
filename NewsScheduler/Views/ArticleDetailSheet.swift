//
//  ArticleDetailSheet.swift
//  NewsScheduler
//
//  Sheet for displaying full article details and opening in Apple News+
//

import SwiftUI

struct ArticleDetailSheet: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var backendService = BackendService()

    let article: Article

    @State private var showCopiedFeedback = false
    @State private var isLiked = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Source and Time
                    HStack {
                        Text(article.source)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)

                        Spacer()

                        Text(article.relativeTime)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    // Title
                    Text(article.title)
                        .font(.title2)
                        .fontWeight(.bold)
                        .lineLimit(nil)

                    // Author
                    if let author = article.author {
                        Text("By \(author)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    // Topics
                    if !article.topics.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(article.topics, id: \.self) { topic in
                                    TopicTag(topic: topic)
                                }
                            }
                        }
                    }

                    Divider()

                    // Summary
                    if let summary = article.summary, !summary.isEmpty {
                        Text(summary)
                            .font(.body)
                            .foregroundColor(.primary)
                            .lineSpacing(4)
                    }

                    // Keywords
                    if !article.keywords.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Keywords")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)

                            FlowLayout(spacing: 6) {
                                ForEach(article.keywords, id: \.self) { keyword in
                                    Text(keyword)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.gray.opacity(0.1))
                                        .cornerRadius(6)
                                }
                            }
                        }
                        .padding(.top, 8)
                    }

                    Spacer(minLength: 100)
                }
                .padding()
            }
            .navigationTitle("Article Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: toggleLike) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .foregroundColor(isLiked ? .red : .gray)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    // Copied feedback
                    if showCopiedFeedback {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text("Title copied to clipboard")
                                .font(.subheadline)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    // Action buttons
                    HStack(spacing: 12) {
                        // Copy title button
                        Button(action: copyTitle) {
                            Label("Copy Title", systemImage: "doc.on.clipboard")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)

                        // Open in Apple News+ button
                        Button(action: openInAppleNews) {
                            Label("Open Apple News+", systemImage: "newspaper")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
                .background(Color(uiColor: .systemBackground))
            }
        }
    }

    // MARK: - Actions

    private func toggleLike() {
        isLiked.toggle()

        // Track reading history with like status
        Task {
            let historyItem = ReadingHistoryItem.from(article: article, liked: isLiked)
            try? await backendService.submitReadingHistory(historyItem)
        }
    }

    private func copyTitle() {
        UIPasteboard.general.string = article.title

        withAnimation {
            showCopiedFeedback = true
        }

        // Hide feedback after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                showCopiedFeedback = false
            }
        }
    }

    private func openInAppleNews() {
        // Track reading history
        Task {
            let historyItem = ReadingHistoryItem.from(article: article, liked: isLiked)
            try? await backendService.submitReadingHistory(historyItem)
        }

        // Copy title to clipboard
        UIPasteboard.general.string = article.title

        // Show feedback
        withAnimation {
            showCopiedFeedback = true
        }

        // Open Apple News+ app (general app, not specific article)
        if let url = URL(string: "applenews://") {
            UIApplication.shared.open(url)
        } else if let url = URL(string: "https://www.apple.com/apple-news/") {
            // Fallback to web if app not installed
            UIApplication.shared.open(url)
        }

        // Dismiss sheet after brief delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            dismiss()
        }
    }
}

// MARK: - Flow Layout for Keywords

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(
            in: proposal.replacingUnspecifiedDimensions().width,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing
        )
        for (index, subview) in subviews.enumerated() {
            subview.place(at: result.positions[index], proposal: .unspecified)
        }
    }

    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var currentX: CGFloat = 0
            var currentY: CGFloat = 0
            var lineHeight: CGFloat = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)

                if currentX + size.width > maxWidth && currentX > 0 {
                    // Move to next line
                    currentX = 0
                    currentY += lineHeight + spacing
                    lineHeight = 0
                }

                positions.append(CGPoint(x: currentX, y: currentY))

                currentX += size.width + spacing
                lineHeight = max(lineHeight, size.height)
            }

            self.size = CGSize(width: maxWidth, height: currentY + lineHeight)
        }
    }
}

// MARK: - Previews

struct ArticleDetailSheet_Previews: PreviewProvider {
    static var previews: some View {
        ArticleDetailSheet(article: Article.mockArticle)
    }
}
