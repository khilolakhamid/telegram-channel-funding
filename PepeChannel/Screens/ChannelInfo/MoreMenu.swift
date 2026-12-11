//
//  MoreMenu.swift
//  PepeChannel
//
//  The channel's "more" menu (measured from the menu screenshot). "Funding Goal" opens FundingGoalSheet.
//

import SwiftUI

struct MoreMenu: View {
    enum Item: CaseIterable {
        case sendGift, boost, fundingGoal, archivedStories, autoDelete, clearMessages, leave

        var title: String {
            switch self {
            case .sendGift: "Send a Gift"
            case .boost: "Boost Channel"
            case .fundingGoal: "Funding Goal"
            case .archivedStories: "Archived Stories"
            case .autoDelete: "Enable Auto-Delete"
            case .clearMessages: "Clear Messages"
            case .leave: "Leave Channel"
            }
        }

        var icon: String {
            switch self {
            case .sendGift: "MenuGift"
            case .boost: "MenuBoost"
            case .fundingGoal: "MenuFunding"          // vector redraw of the original target icon (design/redrawn)
            case .archivedStories: "MenuArchive"
            case .autoDelete: "MenuTimer"
            case .clearMessages: "MenuClear"
            case .leave: "MenuLeave"
            }
        }
    }

    static let red = Color(red: 235 / 255, green: 77 / 255, blue: 61 / 255)   // #EB4D3D
    static let separator = Color(red: 216 / 255, green: 216 / 255, blue: 218 / 255)

    private let firstBaseline: CGFloat = 37.3
    private let pitch: CGFloat = 42
    private let iconSize: CGFloat = 24.4        // all glyphs on one 28-pt grid → same visual size

    var onSelect: (Item) -> Void

    private var regular: [Item] { Item.allCases.filter { $0 != .leave } }
    private var lastBaseline: CGFloat { firstBaseline + CGFloat(regular.count - 1) * pitch }
    private var separatorY: CGFloat { lastBaseline + 24.5 }
    private var leaveBaseline: CGFloat { separatorY + 37.5 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(regular.enumerated()), id: \.offset) { index, item in
                row(item, color: .black)
                    .alignmentGuide(.top) { _ in -(firstBaseline + CGFloat(index) * pitch - 30) }
            }
            Self.separator
                .frame(width: 226.6 - 18.3 - 18.6, height: 2 / 3)
                .alignmentGuide(.leading) { _ in -18.3 }
                .alignmentGuide(.top) { _ in -separatorY }
            row(.leave, color: Self.red)
                .alignmentGuide(.top) { _ in -(leaveBaseline - 30) }
        }
        .frame(width: 226.6, height: leaveBaseline + 25, alignment: .topLeading)
        .background(.white, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).strokeBorder(.black.opacity(0.08), lineWidth: 1 / 3))
        .shadow(color: .black.opacity(0.12), radius: 24, y: 12)
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    /// One 42-pt row; the text baseline sits 30 pt below the row top, the icon is centred on the text.
    private func row(_ item: Item, color: Color) -> some View {
        Button { onSelect(item) } label: {
            ZStack(alignment: .topLeading) {
                Image(item.icon)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: iconSize, height: iconSize)
                    .foregroundStyle(color)
                    .padding(.leading, 23.8)
                    .padding(.top, 11.6)
                Text(item.title)
                    .font(.system(size: 17))
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .alignmentGuide(.top) { $0[.firstTextBaseline] - 30 }
                    .padding(.leading, 61.3)
            }
            .frame(width: 226.6, height: 42, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview("More menu") {
    MoreMenu { _ in }
        .padding(40)
        .background(TG.background)
}
