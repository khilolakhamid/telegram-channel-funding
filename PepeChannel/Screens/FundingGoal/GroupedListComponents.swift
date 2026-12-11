//
//  GroupedListComponents.swift
//  PepeChannel
//
//  Building blocks of Telegram's grouped sheets: section header and footer, field card, toggle,
//  checkmark list and settings-style row.
//

import SwiftUI

struct SectionHeader: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 13))
            .foregroundStyle(SectionFooter.color)
            .padding(.horizontal, 32)
            .padding(.top, 25)
            .padding(.bottom, 7)
    }
}

struct SectionFooter: View {
    static let color = Color(red: 109 / 255, green: 109 / 255, blue: 114 / 255)   // #6D6D72
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 15))
            .foregroundStyle(Self.color)
            .lineSpacing(0)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 32)
            .padding(.top, 7)
    }
}

struct FieldCard<Content: View>: View {
    var leading: CGFloat = 17
    @ViewBuilder let content: Content

    var body: some View {
        content
            .font(.system(size: 17))
            .tint(TG.blue)
            .padding(.leading, leading)
            .padding(.trailing, 17)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16)
    }
}

/// Settings-style row in its own rounded card (like "My Profile"), purple tile like "Welcome Message".
struct ThankYouNoteRow: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 123 / 255, green: 120 / 255, blue: 255 / 255),   // #7B78FF
                                                  Color(red: 101 / 255, green: 100 / 255, blue: 235 / 255)],  // #6564EB
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 30, height: 30)
                    .overlay {
                        Image("ThankYouNote")
                            .renderingMode(.template)
                            .resizable()
                            .frame(width: 20, height: 23.75)
                            .foregroundStyle(.white)
                            .offset(y: -1)
                    }
                Text("Thank You Note")
                    .font(.system(size: 17))
                    .foregroundStyle(.black)
                    .padding(.leading, 15.7)
                Spacer(minLength: 8)
                Text(isOn ? "On" : "Off")
                    .font(.system(size: 17))
                    .foregroundStyle(TG.secondary)
                    .padding(.trailing, 14.5)
                Image(systemName: "chevron.forward")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(TG.chevron)
            }
            .padding(.leading, 16)
            .padding(.trailing, 15.3)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }
}

/// iOS checkmark list (as in Telegram's "Who can see my phone number"): 52-pt rows, label 62 pt in,
/// blue checkmark in front of the selected row, hairline separators starting under the label.
struct CheckmarkList: View {
    @Binding var selection: Donors

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(Donors.allCases.enumerated()), id: \.element) { i, option in
                Button { selection = option } label: {
                    ZStack(alignment: .leading) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(TG.blue)
                            .opacity(selection == option ? 1 : 0)
                            .padding(.leading, 23)
                        Text(option.rawValue)
                            .font(.system(size: 17))
                            .foregroundStyle(.black)
                            .padding(.leading, 62)
                    }
                    .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                    .contentShape(Rectangle())
                    .overlay(alignment: .top) {
                        if i > 0 {
                            Rectangle().fill(TG.separator).frame(height: TG.hairline)
                                .padding(.leading, 62).padding(.trailing, 15)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == option ? .isSelected : [])
            }
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, 16)
    }
}

struct ToggleCard: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(title, isOn: $isOn)
            .font(.system(size: 17))
            .tint(Color(red: 101 / 255, green: 196 / 255, blue: 102 / 255))   // #65C466
            .padding(.leading, 17)
            .padding(.trailing, 15.3)
            .frame(minHeight: 52)
            .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16)
    }
}
