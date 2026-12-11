//
//  ChannelComponents.swift
//  PepeChannel
//
//  Buttons and rows of the channel info screen.
//

import SwiftUI

struct GlassButton<Label: View>: View {
    let width: CGFloat
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button(action: action) {
            label
                .frame(width: width, height: 44)
                // liquid glass on the hero: 22 % white over the dark gradient, light rim top and bottom
                .background(Capsule().fill(.white.opacity(0.22)))
                .overlay(Capsule().strokeBorder(LinearGradient(
                    colors: [.white.opacity(0.22), .clear, .white.opacity(0.08)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct ActionButton: View {
    let icon: String
    let size: CGSize
    let title: String
    var dimmed = false                          // other buttons fade to 35 % while the menu is open
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Image(icon)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: size.width, height: size.height)
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    // round liquid-glass plate (new Telegram look): 22 % white, light rim top and bottom
                    .background(Circle().fill(.white.opacity(0.22)))
                    .overlay(Circle().strokeBorder(LinearGradient(
                        colors: [.white.opacity(0.28), .clear, .white.opacity(0.1)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
                Text(title)
                    .font(.system(size: 12))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.top, 6)
            }
            .opacity(dimmed ? 0.35 : 1)
            .frame(width: 84, height: 72, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ManageRow: View {
    enum Tint {
        case green, blue, orange
        var gradient: LinearGradient {
            let c: [Color]
            switch self {
            case .green:  c = [Color(red: 137 / 255, green: 231 / 255, blue: 138 / 255), Color(red: 102 / 255, green: 197 / 255, blue: 103 / 255)]
            case .blue:   c = [Color(red: 94 / 255, green: 165 / 255, blue: 248 / 255), Color(red: 60 / 255, green: 131 / 255, blue: 247 / 255)]
            case .orange: c = [Color(red: 248 / 255, green: 197 / 255, blue: 102 / 255), Color(red: 242 / 255, green: 165 / 255, blue: 59 / 255)]
            }
            return LinearGradient(colors: c, startPoint: .top, endPoint: .bottom)
        }
    }

    let icon: String
    let iconSize: CGSize
    let tint: Tint
    let title: String
    let value: String?
    let showsSeparator: Bool
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    .fill(tint.gradient)
                    .frame(width: 30, height: 30)
                    .overlay {
                        Image(icon)
                            .renderingMode(.template)
                            .resizable()
                            .frame(width: iconSize.width, height: iconSize.height)
                            .foregroundStyle(.white)
                    }
                    .topLeading(x: 16, y: 11)

                Text(title)
                    .font(.system(size: 17))
                    .foregroundStyle(.black)
                    .firstBaseline(at: 31.7)
                    .padding(.leading, 61.7)

                HStack(spacing: 0) {
                    Spacer()
                    if let value {
                        Text(value)
                            .font(.system(size: 17))
                            .foregroundStyle(TG.secondary)
                            .padding(.trailing, 14.5)
                    }
                    Image(systemName: "chevron.forward")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(TG.chevron)
                        .padding(.trailing, 15.3)
                }
                .firstBaseline(at: 31.7)
            }
            .frame(maxWidth: .infinity, minHeight: 52, maxHeight: 52, alignment: .topLeading)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                if showsSeparator {
                    TG.separator
                        .frame(height: TG.hairline)
                        .padding(.leading, 60)
                        .padding(.trailing, 16)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
