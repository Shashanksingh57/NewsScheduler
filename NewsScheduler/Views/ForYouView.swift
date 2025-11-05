//
//  ForYouView.swift
//  NewsScheduler
//
//  Main view for personalized article recommendations
//

import SwiftUI

struct ForYouView: View {
    @StateObject private var backendService = BackendService()

    @State private var articles: [Article] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedArticle: Article?
    @State private var showArticleDetail = false

    var body: some View {
        NavigationView {
            ZStack {
                if isLoading && articles.isEmpty {
                    // Initial loading state
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading recommendations...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                } else if let errorMessage = errorMessage, articles.isEmpty {
                    // Error state
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 50))
                            .foregroundColor(.orange)

                        Text("Unable to load articles")
                            .font(.headline)

                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Button(action: loadRecommendations) {
                            Label("Retry", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else if articles.isEmpty {
                    // Empty state
                    VStack(spacing: 16) {
                        Image(systemName: "newspaper")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)

                        Text("No recommendations yet")
                            .font(.headline)

                        Text("Read some articles to get personalized recommendations")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Button(action: loadRecommendations) {
                            Label("Refresh", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                } else {
                    // Article list
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(articles) { article in
                                Button(action: {
                                    selectedArticle = article
                                    showArticleDetail = true
                                }) {
                                    ArticleRow(article: article, showScore: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding()
                    }
                    .refreshable {
                        await refreshRecommendations()
                    }
                }
            }
            .navigationTitle("For You")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 8) {
                        // Connection status indicator
                        Circle()
                            .fill(backendService.isConnected ? Color.green : Color.red)
                            .frame(width: 8, height: 8)

                        if isLoading {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                }
            }
            .sheet(isPresented: $showArticleDetail) {
                if let article = selectedArticle {
                    ArticleDetailSheet(article: article)
                }
            }
            .task {
                await initialLoad()
            }
        }
    }

    // MARK: - Data Loading

    private func initialLoad() async {
        // Test connection first
        await backendService.testConnection()

        // Load recommendations
        await loadRecommendationsAsync()
    }

    private func loadRecommendations() {
        Task {
            await loadRecommendationsAsync()
        }
    }

    private func loadRecommendationsAsync() async {
        isLoading = true
        errorMessage = nil

        do {
            let fetchedArticles = try await backendService.fetchRecommendedArticles(limit: 100)
            await MainActor.run {
                self.articles = fetchedArticles
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    private func refreshRecommendations() async {
        await loadRecommendationsAsync()
    }
}

// MARK: - Previews

struct ForYouView_Previews: PreviewProvider {
    static var previews: some View {
        ForYouView()
    }
}
