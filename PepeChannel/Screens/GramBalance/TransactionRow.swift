//
//  TransactionRow.swift
//  PepeChannel
//
//  One row of the Gram Balance history, with an optional comment, and the initial avatar.
//

import SwiftUI

/// History row, measured from the transaction-list screenshot (3x) with the middle "Gift Purchase" line
/// removed (no gifts here): 40-pt initial avatar, title 17 semibold, date 15 grey, signed amount + the Gram icon.
struct TransactionRow: View {
    let transaction: GramTransaction
    var showsSeparator = true

    static let green = Color(red: 0x5B / 255, green: 0xC6 / 255, blue: 0x3A / 255)   // #5BC63A
    static let red = Color(red: 0xEB / 255, green: 0x4F / 255, blue: 0x3F / 255)     // #EB4F3F

    fileprivate static let dateFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "dd MMM HH:mm"                        // "09 Nov 16:51", like the screenshot
        return f
    }()

    var body: some View {
        let incoming = transaction.kind == .incoming
        let comment = transaction.comment.flatMap { $0.isEmpty ? nil : $0 }
        let amount = AmountLabel(amount: transaction.amount, incoming: incoming)
            .foregroundStyle(incoming ? Self.green : Self.red)
        Group {
            if let comment {
                // Row with a comment: title, the grey field, date. The amount stays on the title line and the
                // field may run under it, up to the row's right margin.
                HStack(alignment: .top, spacing: 0) {
                    InitialAvatar(name: transaction.title, colorSeed: transaction.colorSeed)
                        .padding(.leading, 11)
                    VStack(alignment: .leading, spacing: 0) {
                        titleText.padding(.trailing, 64)
                        CommentBubble(text: comment)
                            .padding(.top, 6)
                            .padding(.bottom, 2)
                        dateText
                    }
                    .padding(.leading, 11.7)
                    .padding(.trailing, 18)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 11)
                .overlay(alignment: .topTrailing) {
                    amount.frame(height: 22).padding(.top, 11).padding(.trailing, 18)
                }
            } else {
                HStack(spacing: 0) {
                    InitialAvatar(name: transaction.title, colorSeed: transaction.colorSeed)
                        .padding(.leading, 11)
                    VStack(alignment: .leading, spacing: 0) { titleText; dateText }
                        .padding(.leading, 11.7)
                    Spacer(minLength: 8)
                    amount.padding(.trailing, 18)
                }
                .frame(height: 64)
            }
        }
        .overlay(alignment: .bottom) {
            if showsSeparator {
                Rectangle()
                    .fill(Color(red: 200 / 255, green: 199 / 255, blue: 203 / 255))
                    .frame(height: 1 / 3)
                    .padding(.leading, 62)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

extension TransactionRow {
    private var titleText: some View {
        Text(transaction.title)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.black)
            .lineLimit(1)
            .frame(height: 22)
    }

    private var dateText: some View {
        Text(Self.dateFormat.string(from: transaction.date))
            .font(.system(size: 15))
            .foregroundStyle(TG.secondary)
            .frame(height: 20)
    }
}

/// Comment that came with the Grams: only the grey field from the reference screenshot (3x): #F6F6F6, radius 9,
/// text only (emoji as typed) in SF Pro 16 regular, hugging the text and wrapping when long.
struct CommentBubble: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 16))
            .tracking(-0.3)
            .lineSpacing(0)
            .foregroundStyle(.black)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 7)
            .padding(.leading, 10)
            .padding(.trailing, 12)
            .background(Color(red: 246 / 255, green: 246 / 255, blue: 246 / 255),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

/// "+20,7" style amount: whole part 17 medium, decimals 14, then the Gram icon.
private struct AmountLabel: View {
    let amount: Double
    let incoming: Bool

    private var text: String {
        var t = Grams.format(abs(amount), fraction: 2)            // "20,70" -> "20,7", "14,00" -> "14"
        while t.hasSuffix("0"), t.contains(",") { t.removeLast() }
        if t.hasSuffix(",") { t.removeLast() }
        return t
    }

    var body: some View {
        let parts = text.split(separator: ",", maxSplits: 1).map(String.init)
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text((incoming ? "+" : "-") + parts[0]).font(.system(size: 17, weight: .medium))
            if parts.count > 1 { Text("," + parts[1]).font(.system(size: 14, weight: .medium)) }
            GemIcon(size: 16)                                   // the Gram icon
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
                .padding(.leading, 3)
        }
    }
}

/// Round avatar with the first letter of the name on one of the four design gradients
/// ("Alexandra" -> "A"). The colour is stable for a name (no random hashValue), or fixed by `colorSeed`.
struct InitialAvatar: View {
    let name: String
    var colorSeed: Int? = nil
    var size: CGFloat = 40

    static let gradients: [[Color]] = [            // design samples, top -> bottom
        [Color(hex: 0x9DDE76), Color(hex: 0x56CD69)],   // green
        [Color(hex: 0xFBC974), Color(hex: 0xFFA45B)],   // orange
        [Color(hex: 0x84ADFF), Color(hex: 0x6863FE)],   // blue
        [Color(hex: 0xDC9EF1), Color(hex: 0xD76EEE)],   // purple
    ]

    static func gradientIndex(for name: String, seed: Int? = nil) -> Int {
        if let seed { return ((seed % gradients.count) + gradients.count) % gradients.count }
        return name.unicodeScalars.reduce(0) { $0 + Int($1.value) } % gradients.count
    }

    var body: some View {
        let initial = name.trimmingCharacters(in: .whitespaces).first.map { String($0).uppercased() } ?? "?"
        Circle()
            .fill(LinearGradient(colors: Self.gradients[Self.gradientIndex(for: name, seed: colorSeed)],
                                 startPoint: .top, endPoint: .bottom))
            .frame(width: size, height: size)
            .overlay(Text(initial).font(.system(size: size * 0.45, weight: .bold, design: .rounded)).foregroundStyle(.white))   // SF Pro Rounded Bold
            .accessibilityHidden(true)
    }
}

#Preview("Transaction rows") {
    VStack(spacing: 0) {
        ForEach(GramTransaction.samples) { TransactionRow(transaction: $0, showsSeparator: $0.id != GramTransaction.samples.last?.id) }
    }
    .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    .padding(16)
    .background(Color(red: 239 / 255, green: 239 / 255, blue: 243 / 255))
}

#Preview("Gram Balance with samples") {
    NavigationStack { GramBalanceView(transactions: GramTransaction.samples) }
}
