import SwiftUI

struct CategoryBar: View {
    let label: String
    let bytes: Int64
    let maxBytes: Int64
    let onSelect: () -> Void

    @State private var hovering = false

    private var fillFraction: Double {
        guard maxBytes > 0 else { return 0 }
        return min(1, Double(bytes) / Double(maxBytes))
    }

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: Theme.Spacing.lg) {
                Text(label)
                    .fontStyle(Theme.Typography.bodyMedium)
                    .foregroundStyle(Theme.Color.textPrimary)
                    .frame(width: 130, alignment: .leading)
                    .lineLimit(1)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Theme.Color.track)
                            .frame(height: 4)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Theme.Color.textPrimary)
                            .frame(width: geo.size.width * fillFraction, height: 4)
                    }
                    .frame(maxHeight: .infinity, alignment: .center)
                }
                .frame(height: 16)

                Text(formatBytesParts(bytes).number + " " + formatBytesParts(bytes).unit)
                    .fontStyle(Theme.Typography.bodyMedium)
                    .foregroundStyle(Theme.Color.textPrimary)
                    .monospacedDigit()
                    .frame(width: 80, alignment: .trailing)
            }
            .padding(.vertical, Theme.Spacing.sm)
            .padding(.horizontal, Theme.Spacing.md)
            .background(hovering ? Theme.Color.textPrimary.opacity(0.04) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.item))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}
