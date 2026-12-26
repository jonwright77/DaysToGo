//
//  NewsSummarySection.swift
//  DaysToGo
//
//  Shows the DeepSeek summary of the news on the reminder's reflection day,
//  with a button to force a fresh summary.
//

import SwiftUI
import DaysToGoKit

struct NewsSummarySection: View {
    @ObservedObject var viewModel: ReminderDetailViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack {
            SectionHeader(title: "News on This Day", systemImage: "newspaper")
            Spacer()
            if viewModel.isLoadingNews {
                ProgressView()
            } else {
                Button {
                    viewModel.loadNewsSummary(forceRefresh: true)
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                        .labelStyle(.iconOnly)
                }
                .disabled(!DeepSeekKeyStore.hasKey)
                .accessibilityLabel("Refresh news summary")
                .accessibilityHint("Asks DeepSeek for a new summary of this day")
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let summary = viewModel.newsSummary {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(summary.items) { item in
                    storyCard(item, in: summary)
                }
                .opacity(viewModel.isLoadingNews ? 0.4 : 1)

                if let note = summary.note {
                    Text(note)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(footer(for: summary))
                    .font(.caption2)
                    .foregroundColor(.secondary)

                if let error = viewModel.newsError {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        } else if viewModel.isLoadingNews {
            HStack(spacing: 8) {
                ProgressView()
                Text("Searching the news and summarising…")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 8)
        } else if let error = viewModel.newsError {
            VStack(alignment: .leading, spacing: 8) {
                Text(error)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                if DeepSeekKeyStore.hasKey {
                    Button("Try Again") {
                        viewModel.loadNewsSummary(forceRefresh: true)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func footer(for summary: NewsSummary) -> String {
        let focus = summary.country.isEmpty ? "Worldwide" : summary.country
        let generated = summary.generatedAt.formatted(date: .abbreviated, time: .omitted)
        return "Focus: \(focus) · Generated \(generated) · Stories from GDELT, Google News and Wikipedia, summarised by DeepSeek — check sources for detail"
    }

    private func storyCard(_ item: NewsSummary.Item, in summary: NewsSummary) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: item.isLocal ? "mappin.circle.fill" : "globe")
                    .foregroundColor(item.isLocal ? .accentColor : .secondary)
                    .font(.caption)
                    .accessibilityLabel(item.isLocal ? "National news" : "World news")
                Text(item.headline)
                    .font(.subheadline.weight(.semibold))
            }
            if !item.summary.isEmpty {
                Text(item.summary)
                    .font(.subheadline)
                    .textSelection(.enabled)
            }
            let sources = summary.sources(for: item)
            if !sources.isEmpty {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) { sourceLinks(sources) }
                    VStack(alignment: .leading, spacing: 4) { sourceLinks(sources) }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private func sourceLinks(_ sources: [NewsSummary.Source]) -> some View {
        ForEach(sources.prefix(3)) { source in
            Link(destination: source.url) {
                Text("\(source.outlet) →")
                    .font(.caption)
                    .lineLimit(1)
            }
            .accessibilityLabel("Read on \(source.outlet): \(source.title)")
        }
    }
}
