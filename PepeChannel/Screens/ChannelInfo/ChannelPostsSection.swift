//
//  ChannelPostsSection.swift
//  PepeChannel
//
//  Posts / Gifts / Media / Links tabs and the posts grid, measured from the reference screenshot (3x):
//  40-pt liquid-glass capsule, 3-pt inset, 34-pt grey pill, 15-pt semibold labels with 21 pt on each side;
//  the capsule hugs the tabs and is centred. Then a 3-column grid of 160-pt tiles with 1-pt gaps.
//

import SwiftUI
import Lottie

struct ChannelMediaTabs: View {
    enum Tab: String, CaseIterable, Identifiable {
        case posts = "Posts", gifts = "Gifts", media = "Media", links = "Links"
        var id: Self { self }
    }

    @Binding var selection: Tab
    @Namespace private var pill

    private static let giftStickers = ["GiftPepeGalaxy", "GiftPepeIce", "GiftPepeLemonMint"]
    private static let pillColor = Color(red: 228 / 255, green: 227 / 255, blue: 232 / 255)   // #E4E3E8
    private static let glassMid  = Color(red: 246 / 255, green: 245 / 255, blue: 250 / 255)   // #F6F5FA

    var body: some View {
        // Hugs the tabs when they fit; once they don't (the Gifts stickers make it wider), the row
        // scrolls inside a full-width capsule, like Telegram's Members / Media / Files / Music / Voice bar.
        ViewThatFits(in: .horizontal) {
            glass(tabs.padding(3)).fixedSize(horizontal: true, vertical: false)
            glass(ScrollView(.horizontal, showsIndicators: false) { tabs.padding(3) }.clipShape(Capsule()))
        }
    }

    private func glass(_ content: some View) -> some View {
        content
        .frame(height: 40)
        .background(
            Capsule().fill(LinearGradient(stops: [
                .init(color: .white, location: 0),
                .init(color: Self.glassMid, location: 0.3),
                .init(color: Self.glassMid, location: 0.7),
                .init(color: .white, location: 1),
            ], startPoint: .top, endPoint: .bottom))
        )
        .overlay(Capsule().strokeBorder(.black.opacity(0.16), lineWidth: TG.hairline))
        .shadow(color: .black.opacity(0.03), radius: 2, y: 1)
    }

    private var tabs: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases) { tab in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selection = tab }
                } label: {
                    HStack(spacing: 0) {
                        Text(tab.rawValue)
                            .font(.system(size: 15, weight: .semibold))
                            .kerning(-0.25)
                            .foregroundStyle(.black)
                        if tab == .gifts {
                            // the channel's three Pepe gifts, animated, right after the label
                            HStack(spacing: 0) {
                                ForEach(Self.giftStickers, id: \.self) { name in
                                    LottieView(animation: .named(name))
                                        .looping()
                                        .frame(width: 20, height: 20)
                                }
                            }
                            .padding(.leading, 4)
                        }
                    }
                        .padding(.horizontal, 21)
                        .frame(height: 34)
                        .background {
                            if selection == tab {
                                Capsule().fill(Self.pillColor)
                                    .matchedGeometryEffect(id: "pill", in: pill)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])

            }
        }
    }
}

/// Post tiles: the photo (or a grey placeholder) with the view counter in the bottom-left corner.
/// Photo posts only, so there is no video duration on the right.
struct PostsGrid: View {
    let views: [String]
    var photos: [String?] = []

    private static let tile = Color(red: 199 / 255, green: 199 / 255, blue: 204 / 255)   // #C7C7CC
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 1), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 1) {
            ForEach(views.indices, id: \.self) { i in
                Self.tile
                    .frame(height: 160)
                    .overlay {
                        if i < photos.count, let name = photos[i] {
                            Image(name).resizable().scaledToFill()
                        }
                    }
                    .clipped()
                    .overlay(alignment: .bottomLeading) {
                        HStack(spacing: 4.6) {
                            Image("Eye")
                                .renderingMode(.template)
                                .resizable()
                                .frame(width: 12.4, height: 7.9)
                            Text(views[i])
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 2)
                        .padding(.leading, 7.3)
                        .padding(.bottom, 9)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Post, \(views[i]) views")
            }
        }
    }
}
