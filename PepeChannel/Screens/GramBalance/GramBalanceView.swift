//
//  GramBalanceView.swift
//  PepeChannel
//

import SwiftUI
import Lottie

/// Gram Balance page, opened by tapping the Funding Goal card. Copied from the two reference screenshots (3x):
/// Proceeds Overview (what can be withdrawn now / everything raised; new money is held for a while),
/// the Withdraw card, and the transaction history under three tabs. The gem picture and the "Use Grams..." text
/// of the original are left out (design). Every amount is 0 for now, so the history shows its empty state;
/// pass `transactions` (see TransactionRow.swift) once real data exists.
struct GramBalanceView: View {
    var available: Double = 0
    var lifetime: Double = 0
    var transactions: [GramTransaction] = []

    enum Tab: String, CaseIterable { case all = "All Transactions", incoming = "Incoming", outgoing = "Outgoing" }

    @Environment(\.dismiss) private var dismiss
    @State private var tab: Tab = .all
    @State private var isScrolled = false               // page scrolled -> the balance appears on the right of the bar
    @Namespace private var pillSpace

    static let sectionGrey = Color(red: 109 / 255, green: 109 / 255, blue: 113 / 255)   // #6D6D71

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                Text("PROCEEDS OVERVIEW")
                    .font(.system(size: 13))
                    .foregroundStyle(Self.sectionGrey)
                    .frame(maxWidth: .infinity, minHeight: 16, alignment: .leading)
                    .padding(.horizontal, 32)
                    .padding(.top, 6)                        // y 130 (content starts under the 124-pt bar)
                    .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).minY < 2 } action: { moved in
                        withAnimation(.easeOut(duration: 0.2)) { isScrolled = moved }   // balance appears on the right
                    }

                overviewCard.padding(.top, 7)                // y 209 ... 327
                withdrawCard.padding(.top, 31)
                Color.clear.frame(height: 33)                // gap outside the header, so the tabs pin right under the bar

                Section {
                    history.padding(.top, 16)
                } header: {
                    BalanceTabs(selection: $tab, pillSpace: pillSpace)
                        .padding(.horizontal, 32)            // pinned under the bar (y 124) while the list scrolls under it
                }
            }
            .padding(.bottom, 34)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) { navBar }
        .background(TG.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Bar: back button, small title and balance (appear after scrolling)

    private var navBar: some View {
        ZStack(alignment: .top) {
            // soft fade under the bar: solid to y 104, then fades out by y 140 (rows and tabs show through it)
            LinearGradient(stops: [.init(color: TG.background, location: 0), .init(color: TG.background, location: 104 / 140),
                                   .init(color: TG.background.opacity(0.85), location: 116 / 140), .init(color: TG.background.opacity(0), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 140)
                .padding(.top, -59)
                .frame(height: 65, alignment: .top)
                .allowsHitTesting(false)
            HStack(alignment: .top) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.black)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.85), in: Circle())
                        .overlay(Circle().stroke(.black.opacity(0.08), lineWidth: 0.5))
                        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("Balance").font(.system(size: 14))
                    HStack(spacing: 2) {
                        GemIcon(size: 14)
                        Text(Grams.short(available))
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
                .padding(.top, 3)
                .opacity(isScrolled ? 1 : 0)
            }
            .padding(.leading, 16).padding(.trailing, 18)
            .padding(.top, 5)                                // 59 + 5 = 64
            Text("Gram Balance")
                .font(.system(size: 17, weight: .semibold))
                .padding(.top, 15)                           // centre y 84, always shown (no big title)
        }
        .frame(height: 65)                                   // 59 + 65 = 124: where the tabs stick
    }

    // MARK: Proceeds Overview

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            proceedsRow(amount: available, label: "Balance Available to Withdraw").padding(.top, 8)
            proceedsRow(amount: lifetime, label: "Total Raised All Time").padding(.top, 21)
            Spacer(minLength: 0)
        }
        .padding(.leading, 16.5)
        .frame(maxWidth: .infinity, minHeight: 118, maxHeight: 118, alignment: .topLeading)
        .background(.white, in: RoundedRectangle(cornerRadius: TG.cardRadius, style: .continuous))
        .padding(.horizontal, TG.sideInset)
    }

    private func proceedsRow(amount: Double, label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                GemIcon(size: 17).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
                    .padding(.trailing, 7)
                Text(Grams.short(amount))
                    .font(.system(size: 18, weight: .semibold))
                Text(Grams.usd(amount))
                    .font(.system(size: 13))
                    .foregroundStyle(TG.secondary)
                    .padding(.leading, 5)
            }
            .frame(height: 22)
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(TG.secondary)
                .frame(height: 17)
        }
    }

    // MARK: Withdraw

    private var withdrawCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                LottieView(animation: .named("DiamondProgress"))   // design: only here the 3D gem sticker stays
                    .looping()
                    .frame(width: 60, height: 60)
                    .padding(-7)
                Text(Grams.short(available))
                    .font(.system(size: 52, weight: .semibold))
            }
            .frame(height: 46)
            .padding(.top, 20)
            Text(Grams.usd(available))
                .font(.system(size: 18))
                .foregroundStyle(TG.secondary)
                .frame(height: 22)
                .padding(.top, 4)
            Button {
                // withdrawal flow comes later
            } label: {
                Text("Withdraw")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(TG.blue, in: Capsule())
                    .shadow(color: TG.blue.opacity(0.2), radius: 8, y: 6)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 172, maxHeight: 172)
        .background(.white, in: RoundedRectangle(cornerRadius: TG.cardRadius, style: .continuous))
        .padding(.horizontal, TG.sideInset)
    }

    // MARK: History

    private var history: some View {
        let shown = transactions.filter {
            switch tab { case .all: true; case .incoming: $0.kind == .incoming; case .outgoing: $0.kind == .outgoing }
        }
        return Group {
            if shown.isEmpty {
                Text("No transactions yet")
                    .font(.system(size: 15))
                    .foregroundStyle(TG.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                VStack(spacing: 0) {
                    ForEach(shown) { t in TransactionRow(transaction: t, showsSeparator: t.id != shown.last?.id) }
                }
            }
        }
        .background(.white, in: RoundedRectangle(cornerRadius: TG.cardRadius, style: .continuous))
        .padding(.horizontal, TG.sideInset)
    }
}

#Preview("Gram Balance") {
    NavigationStack { GramBalanceView() }
}
