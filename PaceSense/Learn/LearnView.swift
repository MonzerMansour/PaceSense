//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

@_spi(TestingSupport) import SpeziAccount
import SwiftUI


struct LearnView: View {
    @Environment(Account.self) private var account: Account?
    @Binding private var presentingAccount: Bool
    
    @AppStorage(StorageKeys.homeTabSelection) private var selectedTab = HomeView.Tabs.today
    @AppStorage(StorageKeys.coachPendingPrompt) private var coachPendingPrompt = ""
    
    @State private var selectedTag = "All"
    @State private var searchText = ""
    
    
    private var filteredArticles: [LearnArticle] {
        let tagged = LearnArticle.articles(tag: selectedTag)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return tagged }
        return tagged.filter {
            $0.title.localizedCaseInsensitiveContains(query)
            || $0.tag.localizedCaseInsensitiveContains(query)
            || $0.markdown.localizedCaseInsensitiveContains(query)
        }
    }
    
    
    var body: some View {
        NavigationStack {
            articleList
                .navigationTitle("Learn")
                .searchable(text: $searchText, prompt: "Search pacing topics")
                .navigationDestination(for: LearnArticle.self) { article in
                    LearnArticleDetailView(article: article) {
                        askCoach(about: article)
                    }
                }
                .toolbar {
                    if account != nil {
                        AccountButton(isPresented: $presentingAccount)
                    }
                }
        }
    }
    
    
    private var articleList: some View {
        List {
            tagFilterSection
            Section {
                ForEach(filteredArticles) { article in
                    NavigationLink(value: article) {
                        LearnArticleRow(article: article)
                    }
                }
            } footer: {
                Text("\(filteredArticles.count) cards · education stubs for demos")
            }
        }
    }
    
    
    private var tagFilterSection: some View {
        Section {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    tagChip("All")
                    ForEach(LearnArticle.allTags, id: \.self, content: tagChip)
                }
                .padding(.vertical, 4)
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        }
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
    
    
    private func tagChip(_ tag: String) -> some View {
        Button {
            selectedTag = tag
        } label: {
            Text(tag)
                .font(.subheadline.weight(selectedTag == tag ? .semibold : .regular))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selectedTag == tag ? Color.accentColor.opacity(0.2) : Color.clear, in: Capsule())
                .overlay(Capsule().strokeBorder(.quaternary))
        }
        .buttonStyle(.plain)
    }
    
    
    private func askCoach(about article: LearnArticle) {
        coachPendingPrompt = """
            Explain “\(article.title)” in simple pacing language and give me 2 actions I can try today \
            using my check-in and step budget. Stay non-clinical.
            """
        selectedTab = .coach
    }
}


private struct LearnArticleRow: View {
    let article: LearnArticle
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(article.title)
                .font(.headline)
            HStack(spacing: 8) {
                Text(article.tag)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.thinMaterial, in: Capsule())
                Text("\(article.readingMinutes) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}


struct LearnArticleDetailView: View {
    let article: LearnArticle
    var onAskCoach: (() -> Void)?
    
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                metaRow
                markdownBody
                if let onAskCoach {
                    Button("Ask Coach about this", action: onAskCoach)
                        .buttonStyle(.borderedProminent)
                }
                Text(article.sourceLine)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(article.title)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    
    private var metaRow: some View {
        HStack {
            Text(article.tag)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.thinMaterial, in: Capsule())
            Text("\(article.readingMinutes) min read")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    
    
    @ViewBuilder private var markdownBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(markdownBlocks.enumerated()), id: \.offset) { _, block in
                markdownBlockView(block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    
    private var markdownBlocks: [String] {
        article.markdown
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            // Navigation already shows the title; skip a leading "# …" heading.
            .filter { block in
                !(block.hasPrefix("# ") && !block.contains("\n"))
            }
    }
    
    
    @ViewBuilder
    private func markdownBlockView(_ block: String) -> some View {
        if let attributed = try? AttributedString(
            markdown: block,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            Text(attributed)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text(block)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}


#Preview {
    LearnView(presentingAccount: .constant(false))
        .previewWith {
            AccountConfiguration(service: InMemoryAccountService())
        }
}
