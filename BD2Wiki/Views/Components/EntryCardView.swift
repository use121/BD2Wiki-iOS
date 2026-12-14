import SwiftUI

struct EntryPortraitCard: View {
    let node: GameKeeEntryNode

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))

                GameKeeRemoteImage(url: node.resolvedIconURL, smartPortraitFit: true) {
                    ProgressView()
                        .scaleEffect(0.8)
                } failure: {
                    Image(systemName: node.resolvedIconURL == nil ? "book.closed" : "person.crop.rectangle")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 142)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            )

            Text(node.name)
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .padding(6)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 1)
    }
}

struct UpdateArticleRow: View {
    let item: GameKeeUpdateItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let thumbURL = item.firstThumbURL {
                ZStack {
                    Color(.secondarySystemFill)
                    GameKeeRemoteImage(url: thumbURL, smartPortraitFit: false) {
                        ProgressView()
                            .scaleEffect(0.7)
                    } failure: {
                        Image(systemName: "doc.richtext")
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 72, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                if !item.summary.isEmpty {
                    Text(item.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 12) {
                    if item.viewCount > 0 {
                        Label(Self.formatCount(item.viewCount), systemImage: "eye")
                    }
                    if item.likeCount > 0 {
                        Label("\(item.likeCount)", systemImage: "hand.thumbsup")
                    }
                }
                .font(.caption2)
                .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }

    private static func formatCount(_ count: Int) -> String {
        if count >= 10_000 {
            return String(format: "%.1f万", Double(count) / 10_000.0)
        }
        return "\(count)"
    }
}
