//
//  GoalProgressBar.swift
//  PepeChannel
//
//  Progress bar of the goal card: gradient fill with a shimmer, the 3D gem at its head and sparkle stars
//  drifting back from the gem. While money comes in the stars speed up and grow and the gem grows a little.
//

import SwiftUI
import Lottie

/// 16-pt track; the fill is the comet tail and the animated diamond is its head.
struct GoalProgressBar: View {
    let progress: Double
    /// Money just came in and the bar is filling (design): the gem grows a little and its stars rush back,
    /// bigger and brighter. Lasts as long as the fill moves; at rest nothing changes.
    @State private var isFilling = false
    @State private var fillReset: Task<Void, Never>?
    @State private var clock = DustClock()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Comet tail: colours picked from the designer's sample, light at the start, deeper blue at the gem.
    private static let tail = LinearGradient(
        colors: [
            Color(red: 145 / 255, green: 196 / 255, blue: 249 / 255),   // #91C4F9
            Color(red: 99 / 255, green: 169 / 255, blue: 248 / 255),    // #63A9F8
            Color(red: 66 / 255, green: 144 / 255, blue: 247 / 255),    // #4290F7
        ],
        startPoint: .leading, endPoint: .trailing)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let gemX = min(max(11, progress * w - 6), w - 19)   // at 0 the gem sits a bit left so it hides the start of the track
            // the fill ends 4 pt past the gem centre, so its rounded end stays hidden under the diamond
            let fill: CGFloat = progress <= 0 ? 0 : (progress >= 1 ? w : gemX + 4)
            ZStack(alignment: .leading) {
                Capsule().fill(Color(red: 242 / 255, green: 242 / 255, blue: 244 / 255))
                Capsule()
                    .fill(Self.tail)
                    .overlay { TailWaves() }
                    .clipShape(Capsule())
                    .frame(width: fill)
                TimelineView(.animation(paused: reduceMotion)) { context in
                    let _ = clock.step(to: context.date, boostTarget: isFilling ? 1 : 0)
                    ZStack {
                        if !reduceMotion {
                            SparkleDust(run: min(90, max(0, gemX - 12)), clock: clock)
                                .opacity(gemX - 12 >= 8 ? 1 : 0)                     // no dust while nothing is collected
                                .animation(.easeInOut(duration: 0.5), value: gemX - 12 >= 8)
                        }
                        LottieView(animation: .named("DiamondProgress"))   // 3D gem sticker
                            .looping()
                            .frame(width: 38, height: 38)
                            .scaleEffect(1 + 0.2 * clock.boost)     // grows with the boost, eases back fast
                    }
                }
                .frame(width: 38, height: 38)
                .position(x: gemX, y: 8)
                .allowsHitTesting(false)
            }
            .animation(.timingCurve(0.25, 0.8, 0.25, 1, duration: 0.7), value: progress)
        }
        .frame(height: 16)
        .onChange(of: progress) { old, new in
            guard new > old else { return }
            isFilling = true
            fillReset?.cancel()
            fillReset = Task { @MainActor in
                try? await Task.sleep(for: .seconds(0.6))
                if !Task.isCancelled { isFilling = false }
            }
        }
    }
}

/// Shimmer: one continuous 160 pt wave, white highlight -> deeper blue -> white, 4 s per period.
/// Light and dark balance out, so the sample colours stay true while the shimmer is clearly visible.
struct TailWaves: View {
    private static let deep = Color(red: 30 / 255, green: 110 / 255, blue: 240 / 255).opacity(0.16)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let p = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4) / 4
            GeometryReader { g in
                HStack(spacing: 0) {
                    ForEach(0..<Int(g.size.width / 160) + 2, id: \.self) { _ in
                        LinearGradient(stops: [
                            .init(color: Self.deep, location: 0),
                            .init(color: .white.opacity(0.24), location: 0.5),
                            .init(color: Self.deep, location: 1),
                        ], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 160)
                    }
                }
                .offset(x: -160 * p)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Sparkles drifting back from the gem (the gem stays in place)

/// One clock for the gem's stars: each star keeps its own phase, and the boost (0 = calm, 1 = filling) only changes
/// their speed and size (opacity stays). The boost eases in and out in ~0.15 s, so no star pops in or out (design).
final class DustClock {
    static let delays: [Double] = [0.0, 0.6, 1.2, 0.3, 0.9, 1.5]
    private(set) var phases: [Double] = DustClock.delays.map { (1 - $0 / 1.8).truncatingRemainder(dividingBy: 1) }
    private(set) var boost: Double = 0
    private var last: Date?

    func step(to now: Date, boostTarget: Double) {
        let dt = last.map { min(0.05, now.timeIntervalSince($0)) } ?? 0
        last = now
        boost += (boostTarget - boost) * min(1, dt * 14)
        let period = 1.8 - 1.2 * boost                      // 1.8 s calm, 0.6 s while filling
        for i in phases.indices { phases[i] = (phases[i] + dt / period).truncatingRemainder(dividingBy: 1) }
    }
}

struct SparkleDust: View {
    /// How far the sparkles may drift to the left (never past the start of the bar).
    let run: CGFloat
    let clock: DustClock

    /// Comet dust (sparkle star): born behind the gem, drifts back and fades.
    private static let dy: [CGFloat] = [-9, 8, -3, -5, 4, 1]
    private static let size: [CGFloat] = [9, 8, 7, 7, 6, 8]

    var body: some View {
        let b = clock.boost, peak = 0.4   // opacity stays the same while boosted (design)
        ZStack {
            ForEach(clock.phases.indices, id: \.self) { i in
                let p = clock.phases[i]
                let alpha = p < 0.15 ? p / 0.15 * peak : (p < 0.75 ? peak : peak * (1 - (p - 0.75) / 0.25))
                Image("Sparkle")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: Self.size[i], height: Self.size[i])
                    .foregroundStyle(.white)
                    .scaleEffect((0.8 - 0.2 * p) * (1 + 0.75 * b))
                    .rotationEffect(.degrees(90 * p))
                    .offset(x: -10 - 6 - (run - 6) * p, y: Self.dy[i])   // constant speed: smooth drift, no stop
                    .opacity(alpha)
            }
        }
        .frame(width: 38, height: 38)
        .allowsHitTesting(false)
    }
}
