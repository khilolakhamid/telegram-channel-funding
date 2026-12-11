//
//  BalanceTabs.swift
//  PepeChannel
//

import SwiftUI

/// All Transactions / Incoming / Outgoing in a 329 x 40 pt glass capsule. Every tab gets the same extra room
/// around its label, so all three always fit inside the outline (the original lets "Outgoing" touch the edge).
struct BalanceTabs: View {
    @Binding var selection: GramBalanceView.Tab
    let pillSpace: Namespace.ID

    var body: some View {
        EqualPaddingRow {
            ForEach(GramBalanceView.Tab.allCases, id: \.self) { t in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selection = t }
                } label: {
                    Text(t.rawValue)
                        .font(.system(size: 15, weight: .medium))   // measured from the screenshot
                        .foregroundStyle(.black)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background {
                            if selection == t {
                                Capsule().fill(Color(red: 229 / 255, green: 229 / 255, blue: 234 / 255))
                                    .matchedGeometryEffect(id: "pill", in: pillSpace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == t ? .isSelected : [])
            }
        }
        .padding(3)
        .frame(height: 40)
        .background(.ultraThinMaterial, in: Capsule())
        .background(Color(red: 250 / 255, green: 250 / 255, blue: 254 / 255).opacity(0.85), in: Capsule())
        .overlay(Capsule().strokeBorder(Color(red: 220 / 255, green: 220 / 255, blue: 224 / 255), lineWidth: 1))
        .shadow(color: .black.opacity(0.04), radius: 7, y: 4)
    }
}

/// Lays children out in a row; whatever width is left after their natural widths is shared out equally.
struct EqualPaddingRow: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let natural = subviews.map { $0.sizeThatFits(.unspecified) }
        let w = proposal.width ?? natural.reduce(0) { $0 + $1.width }
        return CGSize(width: w, height: proposal.height ?? (natural.map(\.height).max() ?? 0))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let natural = subviews.map { $0.sizeThatFits(ProposedViewSize(width: nil, height: bounds.height)).width }
        let extra = max(0, bounds.width - natural.reduce(0, +)) / CGFloat(max(subviews.count, 1))
        var x = bounds.minX
        for (i, s) in subviews.enumerated() {
            let w = natural[i] + extra
            s.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: w, height: bounds.height))
            x += w
        }
    }
}
