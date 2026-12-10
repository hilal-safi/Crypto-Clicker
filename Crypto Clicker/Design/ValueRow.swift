import SwiftUI
import CryptoClickerKit

/// A label and its value on one line, or the value under the label once it won't fit beside it, so
/// a long figure (every digit of a late-game balance, a range of two of them) never wraps into a
/// ragged right-hand column. For the Income and Statistics lists.
struct ValueRow: View {
    let title: String
    let value: String
    /// A second figure under the value, such as its share of a total.
    var detail: String? = nil
    var bold = false

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                titleText
                    .fixedSize()
                Spacer(minLength: 12)
                figures(alignment: .trailing)
                    .fixedSize()
            }
            VStack(alignment: .leading, spacing: 3) {
                titleText
                    .fixedSize(horizontal: false, vertical: true)
                figures(alignment: .leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private var titleText: some View {
        Text(title)
            .fontWeight(bold ? .bold : .regular)
    }

    private func figures(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(value)
                .fontWeight(bold ? .bold : .regular)
                .foregroundStyle(bold ? AnyShapeStyle(.primary) : AnyShapeStyle(.subtext))
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
            if let detail {
                Text(detail)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.subtext)
            }
        }
        .monospacedDigit()
    }
}
