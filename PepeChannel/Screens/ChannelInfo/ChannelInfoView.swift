//
//  ChannelInfoView.swift
//  PepeChannel
//
//  Channel info screen (Telegram iOS style): hero with the avatar and gift bubbles, round action buttons,
//  the "more" menu, the Funding Goal card, info and manage cards, and the posts grid.
//  The web preview (preview/index.html) mirrors these numbers 1:1.
//

import SwiftUI
import Lottie

struct ChannelInfoView: View {
    var channel = ChannelInfo()
    var onBack: () -> Void = {}
    var onAddStory: () -> Void = {}
    var onEdit: () -> Void = {}
    var onMenuAction: (MoreMenu.Item) -> Void = { _ in }

    @State private var isMoreMenuOpen = false
    @State private var isFundingGoalPresented = false
    @State private var fundingGoal: FundingGoal?          // saved by "Create Goal"
    @State private var mediaTab: ChannelMediaTabs.Tab = .posts
    @State private var isBalanceShown = false             // Gram Balance page, opened by tapping the goal card

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header                                  // y 76 ... 284
                actions                                 // y 284 ... 342 (the round buttons reach from 272 to 344)
                    .padding(.top, -12)
                    .padding(.bottom, -2)
                    .overlay(alignment: .topTrailing) { moreMenuOverlay }
                    .zIndex(1)                          // menu draws above the cards
                if let goal = fundingGoal {
                    FundingGoalCard(goal: goal) {
                        // Demo until the payment flow exists: every tap adds 5 Grams, so the bar animation can be checked.
                        withAnimation { fundingGoal?.raised = min(goal.amount, goal.raised + 5) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { isBalanceShown = true }   // the card opens the Gram Balance page (Send Money keeps its own tap)
                    .padding(.top, 32)                  // 16 pt below the dark hero, like the info card
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
                infoCard.padding(.top, fundingGoal == nil ? 32 : 24)   // y 374 ... 512 without a goal
                manageCard.padding(.top, 24)            // y 536 ... 692
                ChannelMediaTabs(selection: $mediaTab)
                    .padding(.top, 24)                  // y 716 ... 756
                PostsGrid(views: channel.postViews, photos: channel.postPhotos)
                    .padding(.horizontal, -TG.sideInset)  // grid runs edge to edge
                    .padding(.top, 16)                  // y 772 ... 932
            }
            .padding(.horizontal, TG.sideInset)
            .padding(.top, 17)                          // 59 (safe area) + 17 = 76
            .background(alignment: .top) {
                HeroBubbles(layer: .back, channel: channel)               // bubbles at the back of the orbit: behind the avatar
                    .frame(height: 300)
                    .offset(y: -59)
            }
            .background(alignment: .top) {
                ProfileHero()
                    .frame(height: ProfileHero.height)
                    .offset(y: -59)                     // from the very top of the screen (behind the status bar)
            }
            .overlay(alignment: .top) {
                HeroBubbles(layer: .front, channel: channel)              // bubbles passing in front: above the avatar and the name
                    .frame(height: 300)
                    .offset(y: -59)
            }
            // no extra bottom padding: the scroll view already keeps the 34-pt home-indicator area free
            .contentShape(Rectangle())
            .onTapGesture { closeMenu() }               // tap anywhere outside closes the menu
        }
        .scrollIndicators(.hidden)
        .background(alignment: .top) {
            // dark behind the hero (also when pulling down), the usual grey further down
            VStack(spacing: 0) {
                ProfileHero.edge.frame(height: 300)
                TG.background
            }
            .ignoresSafeArea()
        }
        .overlay(alignment: .top) { navBar.padding(.top, 5) }   // 59 + 5 = 64
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $isBalanceShown) { GramBalanceView() }
        .sheet(isPresented: $isFundingGoalPresented) {
            FundingGoalSheet { goal in
                var saved = goal
                saved.raised = min(20, goal.amount)        // demo: 20 Grams already donated, as in the mock-up
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { fundingGoal = saved }
            }
        }
    }

    // MARK: Navigation buttons (back / add story / Edit)

    private var navBar: some View {
        HStack(spacing: 0) {
            GlassButton(width: 44, action: onBack) {
                Image("Back")
                    .renderingMode(.template)
                    .resizable()
                    .foregroundStyle(.white)
                    .frame(width: 22.4, height: 22.4)
                    .offset(x: -3, y: -0.5)
            }
            Spacer()
            GlassButton(width: 44, action: onAddStory) {
                Image("AddStory")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 31, height: 31)
                    .foregroundStyle(.white)
            }
            GlassButton(width: 56, action: onEdit) {
                Text("Edit")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
            }
            .padding(.leading, 12)
        }
        .padding(.horizontal, TG.sideInset)
    }

    // MARK: Avatar, name, subscribers

    private var header: some View {
        ZStack(alignment: .top) {
            Image("Avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 110, height: 110)
                .scaleEffect(1.08)                      // photo slightly zoomed inside the circle
                .offset(y: 7)                           // head lowered away from the top edge
                .frame(width: 110, height: 110)
                .background(Color(red: 199 / 255, green: 250 / 255, blue: 105 / 255))  // photo's own green
                .clipShape(Circle())

            HStack(alignment: .center, spacing: 4) {
                Text(channel.name)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white)
                LottieView(animation: .named("PepeStatus"))     // emoji status: the Pepe sticker
                    .looping()
                    .frame(width: 28, height: 28)
                if channel.isVerified {
                    Image("Verified")                    // blue badge, white tick (asset renders as original)
                        .resizable()
                        .frame(width: 24, height: 24)        // design: a bit larger, like the reference
                        .padding(.top, 2)
                }
            }
            .firstBaseline(at: 145)                              // 221 - 76

            Text("\(TG.grouped(channel.subscribers)) subscribers")
                .font(.system(size: 17))
                .foregroundStyle(Color(red: 184 / 255, green: 185 / 255, blue: 187 / 255))   // #B8B9BB on the dark hero
                .firstBaseline(at: 168.7)                        // 244.7 - 76
        }
        .frame(maxWidth: .infinity, minHeight: 208, alignment: .top)
    }

    // MARK: Quick actions

    private var actions: some View {
        HStack(spacing: 0) {
            ActionButton(icon: "LiveStream", size: CGSize(width: 19.7, height: 20.7), title: "live stream",
                         dimmed: isMoreMenuOpen, action: closeMenu)
            ActionButton(icon: "Mute", size: CGSize(width: 17.9, height: 20.7), title: "mute",
                         dimmed: isMoreMenuOpen, action: closeMenu)
            ActionButton(icon: "Search", size: CGSize(width: 21.6, height: 21.6), title: "search",   // bolder stroke baked into the SVG
                         dimmed: isMoreMenuOpen, action: closeMenu)
            ActionButton(icon: "More", size: CGSize(width: 20.7, height: 5.6), title: "more") {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) { isMoreMenuOpen.toggle() }
            }
        }
    }

    // MARK: "more" menu

    @ViewBuilder private var moreMenuOverlay: some View {
        if isMoreMenuOpen {
            MoreMenu { item in
                closeMenu()
                if item == .fundingGoal {
                    isFundingGoalPresented = true
                }
                onMenuAction(item)
            }
            .offset(y: 58 + 6.7)                        // 6.7 pt below the buttons, right edge on the card edge
            .transition(.scale(scale: 0.25, anchor: UnitPoint(x: 0.85, y: 0)).combined(with: .opacity))
        }
    }

    private func closeMenu() {
        guard isMoreMenuOpen else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) { isMoreMenuOpen = false }
    }

    // MARK: Share link + description

    private var infoCard: some View {
        ZStack(alignment: .topLeading) {
            Text("share link")
                .font(.system(size: 14))
                .foregroundStyle(.black)
                .firstBaseline(at: 27.7)
                .padding(.leading, 17)

            Text(channel.shareLink)
                .font(.system(size: 17))
                .foregroundStyle(TG.blue)
                .firstBaseline(at: 49.7)
                .padding(.leading, 17)

            Image("QR")
                .renderingMode(.template)
                .resizable()
                .frame(width: 25.2, height: 25.2)
                .foregroundStyle(TG.blue)
                .topLeading(x: 306, y: 21.6)

            TG.separator
                .frame(height: TG.hairline)
                .padding(.horizontal, 16)
                .topLeading(x: 0, y: 68.5)

            Text("description")
                .font(.system(size: 14))
                .foregroundStyle(.black)
                .firstBaseline(at: 97.7)
                .padding(.leading, 16.7)

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(channel.about)
                    .font(.system(size: 17))
                    .foregroundStyle(.black)
                Image("FrogEmoji")
                    .resizable()
                    .frame(width: 23, height: 23)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 5 }
            }
            .firstBaseline(at: 118.7)
            .padding(.leading, 16.7)
        }
        .frame(maxWidth: .infinity, minHeight: 138, maxHeight: 138, alignment: .topLeading)
        .background(.white, in: RoundedRectangle(cornerRadius: TG.cardRadius, style: .continuous))
    }

    // MARK: Administrators / Subscribers / Channel Settings

    private var manageCard: some View {
        VStack(spacing: 0) {
            ManageRow(icon: "Shield", iconSize: CGSize(width: 28, height: 28), tint: .green,
                      title: "Administrators", value: "\(channel.administrators)", showsSeparator: true)
            ManageRow(icon: "People", iconSize: CGSize(width: 25, height: 13.8), tint: .blue,
                      title: "Subscribers", value: TG.grouped(channel.subscribers), showsSeparator: true)
            ManageRow(icon: "ChannelSettings", iconSize: CGSize(width: 26, height: 25), tint: .orange,
                      title: "Channel Settings", value: nil, showsSeparator: false)
        }
        .background(.white, in: RoundedRectangle(cornerRadius: TG.cardRadius, style: .continuous))
    }
}

// MARK: - Previews

#Preview("Pepe — channel info") {
    NavigationStack {
        ChannelInfoView()
    }
}
