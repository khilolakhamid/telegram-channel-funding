//
//  FundingGoalCard.swift
//  PepeChannel
//
//  The goal card on the channel screen: title, raised / goal amount, progress bar and Send Money.
//  When the goal is reached the card is meant to disappear, so the 100 % state is never shown.
//

import SwiftUI

struct FundingGoalCard: View {
    let goal: FundingGoal
    var onSendMoney: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(goal.title)
                .font(.system(size: 17))
                .foregroundStyle(.black)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .firstTextBaseline, spacing: 3) {           // SF Pro Rounded, tight
                GlossyNumber(text: Grams.short(goal.raised))
                Text("/ \(Grams.short(goal.amount)) GRAM")
                    .font(.system(size: 20, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(red: 169 / 255, green: 169 / 255, blue: 174 / 255))
            }
            .padding(.top, 7.5)                             // title baseline -> number caps 18 pt (title is its own group)

            GoalProgressBar(progress: goal.progress)       // gem bar under the numbers
                .padding(.top, 12)                          // baseline -> bar 18 pt

            Button(action: onSendMoney) {
                Text("Send Money")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(TG.blue, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 22)                              // bar -> button 22 pt (gem overhang leaves 11 pt)
        }
        .padding(17)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// The raised amount in blue with a glossy shine: a soft light band sweeps across it now and then
/// (0.9-s sweep every 4.5 s), same as the preview.
private struct GlossyNumber: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let shine = Color(red: 207 / 255, green: 227 / 255, blue: 1)   // #CFE3FF

    var body: some View {
        let label = Text(text).font(.system(size: 26, weight: .bold, design: .rounded))
        label
            .foregroundStyle(TG.blue)
            .overlay {
                if !reduceMotion {
                    TimelineView(.animation) { context in
                        let t = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4.5)
                        let p = min(1, t / 0.9)                        // 0...1 during the sweep, then rests
                        GeometryReader { geo in
                            let w = geo.size.width
                            LinearGradient(colors: [Self.shine.opacity(0), Self.shine, Self.shine.opacity(0)],
                                           startPoint: .leading, endPoint: .trailing)
                                .frame(width: w * 0.5)
                                .rotationEffect(.degrees(15))
                                .offset(x: -w * 0.5 + p * w * 1.5)
                                .opacity(p < 1 ? 1 : 0)
                        }
                    }
                    .mask(label)
                    .allowsHitTesting(false)
                }
            }
    }
}
