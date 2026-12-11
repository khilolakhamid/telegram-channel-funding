//
//  Theme.swift
//  PepeChannel
//
//  Design tokens and small layout helpers shared by every screen.
//  All sizes are iOS points measured from the reference screenshots
//  (iPhone 15 Pro / 16 Pro: 393 x 852 pt, top safe area 59 pt).
//

import SwiftUI

enum TG {
    static let blue        = Color(red: 59 / 255, green: 134 / 255, blue: 247 / 255)   // #3B86F7
    static let background  = Color(red: 239 / 255, green: 239 / 255, blue: 243 / 255)  // #EFEFF3
    static let topFade     = Color(red: 251 / 255, green: 251 / 255, blue: 252 / 255)  // #FBFBFC
    static let secondary   = Color(red: 142 / 255, green: 142 / 255, blue: 146 / 255)  // #8E8E92
    static let separator   = Color(red: 200 / 255, green: 199 / 255, blue: 203 / 255)  // #C8C7CB
    static let chevron     = Color(red: 186 / 255, green: 185 / 255, blue: 189 / 255)  // #BAB9BD

    static let sideInset: CGFloat = 16
    static let cardRadius: CGFloat = 26
    static let hairline: CGFloat = 1 / 3

    /// "10 238": Telegram groups digits with a space.
    static func grouped(_ value: Int) -> String {
        groupedFormatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private static let groupedFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = " "
        f.usesGroupingSeparator = true
        return f
    }()
}

extension Color {
    /// `Color(hex: 0x3B86F7)`
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension View {
    /// Places a Text so that its first baseline sits `y` pt below the top of the enclosing
    /// `ZStack(alignment: .top / .topLeading)`. Lets the layout match a screenshot baseline-for-baseline.
    func firstBaseline(at y: CGFloat) -> some View {
        alignmentGuide(.top) { $0[.firstTextBaseline] - y }
    }

    /// Places a view with its top-left corner at (x, y) inside a `ZStack(alignment: .topLeading)`.
    func topLeading(x: CGFloat, y: CGFloat) -> some View {
        alignmentGuide(.leading) { _ in -x }
            .alignmentGuide(.top) { _ in -y }
    }
}
