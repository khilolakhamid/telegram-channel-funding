//
//  ProfileHero.swift
//  PepeChannel
//
//  The dark profile hero and the glass gift bubbles that orbit the avatar (new Telegram profile look).
//

import SwiftUI
import Lottie

/// The six gift bubbles of the new Telegram profile (reference video, studied frame by frame). Soft wobbly glass
/// blobs orbit the avatar clockwise on a flat ellipse, like a carousel seen from the front: big while they pass in
/// front (over the avatar's lower edge and the name), small at the back, where they slip behind the avatar.
/// The glass refracts what is behind it (Metal `bubbleLens`): towards the rim it shows the scene from just outside
/// the bubble. No highlight stripe (design). Inside: the gift sticker on one still frame and twinkling sparkle stars.
/// Drawn twice: `.back` between the hero and the avatar, `.front` above the name; each layer shows only its bubbles.
struct HeroBubbles: View {
    enum Layer { case back, front }
    let layer: Layer
    var channel = ChannelInfo()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let diameter: CGFloat = 66             // box at the very front; the wobbly outline stays inside (~52 pt)
    private static let orbit = (dy: CGFloat(8), a: CGFloat(138), b: CGFloat(52), period: 18.0)   // keep this orbit; bubble size comes from `diameter`
    /// sticker, size factor, extra a, extra b, place on the orbit (0...1). Uneven spacing and sizes, like the video:
    /// the bubbles drift in a loose crowd, not as a symmetric ring.
    private static let bubbles: [(sticker: String, size: CGFloat, da: CGFloat, db: CGFloat, phase: Double)] = [
        // six, like the video: the channel's three gifts + three extra Pepes (hero only)
        ("GiftPepeGalaxy", 1.0, 0, 0, 0), ("HeroPepePink", 0.88, 10, -6, 0.13), ("GiftPepeIce", 0.96, -8, 5, 0.31),
        ("HeroPepeMint", 0.84, 16, 3, 0.47), ("GiftPepeLemonMint", 0.92, -12, -5, 0.63), ("HeroPepeInvert", 0.86, 6, 8, 0.81),
    ]

    struct Placement { let index: Int; let x: CGFloat; let y: CGFloat; let z: Double; let d: CGFloat; let squash: CGFloat }

    static func placements(t: Double, cx: CGFloat) -> [Placement] {
        bubbles.indices.map { i in placement(i, t: t, cx: cx) }
    }

    /// Typed step by step: one long mixed CGFloat / Double expression is too slow for the type checker.
    private static func placement(_ i: Int, t: Double, cx: CGFloat) -> Placement {
        let b = bubbles[i]
        let n = Double(i)
        let th: Double = 2 * Double.pi * (t / orbit.period + b.phase) + Double.pi / 2
        let z: Double = sin(th)                                       // 1 in front (bottom), -1 at the back (top)
        let x: CGFloat = cx + (orbit.a + b.da) * CGFloat(cos(th))
        let bob: Double = 3 * sin(2 * Double.pi * t / 4.3 + n * 2)  // slow vertical drift
        let y: CGFloat = ProfileHero.centre.y + orbit.dy + (orbit.b + b.db) * CGFloat(z) + CGFloat(bob)
        let depth: Double = 0.62 + 0.38 * (z + 1) / 2                // big in front, still well visible at the back
        let squash: Double = 0.035 * sin(2 * Double.pi * t / 2.9 + n * 1.9)   // soft-body squash
        return Placement(index: i, x: x, y: y, z: z, d: diameter * b.size * CGFloat(depth), squash: CGFloat(squash))
    }

    var body: some View {
        GeometryReader { geo in
            let cx = geo.size.width / 2
            TimelineView(.animation(paused: reduceMotion)) { context in
                let t = reduceMotion ? 2 : context.date.timeIntervalSinceReferenceDate
                let all = Self.placements(t: t, cx: cx)
                let shown = all.filter { (layer == .front) == ($0.z > -0.2) }.sorted { $0.z < $1.z }
                ZStack(alignment: .topLeading) {
                    ForEach(shown, id: \.index) { p in
                        GiftBubble(placement: p, sticker: Self.bubbles[p.index].sticker, t: t, screenWidth: geo.size.width, channel: channel)
                            .position(x: p.x, y: p.y)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Wobbly outline of a bubble, like the video: an egg-shaped soft blob whose bulges slowly turn
/// (radius ripples with 2 and 3 lobes). Same formula as the web preview.
private struct BlobShape: Shape {
    var t: Double
    var n: Int
    func path(in rect: CGRect) -> Path {
        let R = min(rect.width, rect.height) / 2
        let nn = Double(n)
        let a2: Double = 0.075 + 0.025 * sin(t / 2.3 + nn)
        let a3: Double = 0.035 + 0.015 * sin(t / 1.7 + nn * 2)
        let p2: Double = t * 2 * Double.pi / 7 + nn
        let p3: Double = -t * 2 * Double.pi / 5.3 + nn * 2
        let k: CGFloat = R / CGFloat(1 + a2 + a3) - 0.7
        var path = Path()
        for j in 0...40 {
            let a: Double = Double(j) / 40 * 2 * Double.pi
            let ripple: Double = 1 + a2 * cos(2 * (a - p2)) + a3 * cos(3 * (a - p3))
            let r: CGFloat = k * CGFloat(ripple)
            let pt = CGPoint(x: rect.midX + r * CGFloat(cos(a)), y: rect.midY + r * CGFloat(sin(a)))
            if j == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

private struct GiftBubble: View {
    let placement: HeroBubbles.Placement
    let sticker: String
    let t: Double
    let screenWidth: CGFloat
    let channel: ChannelInfo

    private static let frame: CGFloat = 90                   // still frame shown for every sticker

    var body: some View {
        let d = placement.d, i = placement.index
        let box = d * 1.6                                    // lens box: the rim looks up to 0.45 R outside the bubble
        let shape = BlobShape(t: t, n: i)
        ZStack {
            // refraction: a copy of the hero behind the bubble, bent by the lens shader
            HeroBackdrop(channel: channel, width: screenWidth)
                .offset(x: box / 2 - placement.x, y: box / 2 - placement.y)
                .frame(width: box, height: box, alignment: .topLeading)
                .clipped()
                .distortionEffect(ShaderLibrary.bubbleLens(.boundingRect, .float(d / 2)),
                                  maxSampleOffset: CGSize(width: d / 4, height: d / 4))
                .frame(width: d, height: d)
            // milky glass, whiter towards the rim, thin light edge
            shape.fill(RadialGradient(stops: [
                .init(color: .white.opacity(0.10), location: 0),
                .init(color: .white.opacity(0.12), location: 0.5),
                .init(color: .white.opacity(0.17), location: 0.75),
                .init(color: .white.opacity(0.30), location: 0.93),
                .init(color: .white.opacity(0.42), location: 1),
            ], center: .center, startRadius: 0, endRadius: d / 2))
            shape.stroke(.white.opacity(0.42), lineWidth: 1.2)
            LottieView(animation: .named(sticker))
                .playbackMode(.paused(at: .frame(Self.frame)))
                .frame(width: d * 0.58, height: d * 0.58)
            ForEach(0..<7, id: \.self) { j in
                let ang: Double = Double(j) * 2 * Double.pi / 7 + Double(i)
                let r: CGFloat = d * (0.27 + 0.08 * CGFloat((j * 3) % 4) / 3)
                let sz: CGFloat = d * (0.07 + 0.035 * CGFloat(j % 3))
                let delay: Double = (Double(j) * 0.34 + Double(i) * 0.5).truncatingRemainder(dividingBy: 2.4)
                let p: Double = (t + 2.4 - delay).truncatingRemainder(dividingBy: 2.4) / 2.4
                let k: Double = (1 - cos(p * 2 * Double.pi)) / 2               // 0 -> 1 -> 0
                Image("Sparkle")
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: sz, height: sz)
                    .foregroundStyle(.white)
                    .scaleEffect(0.4 + 0.6 * k)
                    .opacity(0.85 * k)
                    .offset(x: r * CGFloat(cos(ang)), y: r * CGFloat(sin(ang)))
            }
        }
        .frame(width: d, height: d)
        .clipShape(shape)
        .scaleEffect(x: 1 + placement.squash, y: 1 - placement.squash)
    }
}

/// Plain copy of what sits behind the bubbles (hero, avatar, name, subscribers), laid out in screen coordinates
/// like the real header, so the lens can bend it. Pure SwiftUI (no Lottie), so the Metal shader can sample it.
private struct HeroBackdrop: View {
    let channel: ChannelInfo
    let width: CGFloat
    var body: some View {
        let cx = width / 2
        ZStack(alignment: .topLeading) {
            ProfileHero().frame(width: width, height: ProfileHero.height)
            Image("Avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 110, height: 110)
                .scaleEffect(1.08)
                .offset(y: 7)
                .frame(width: 110, height: 110)
                .background(Color(red: 199 / 255, green: 250 / 255, blue: 105 / 255))
                .clipShape(Circle())
                .position(x: cx, y: ProfileHero.centre.y)
            HStack(spacing: 4) {
                Text(channel.name).font(.system(size: 28, weight: .semibold)).foregroundStyle(.white)
                Color.clear.frame(width: 28, height: 28)          // emoji status spot
                if channel.isVerified {
                    Image("Verified").resizable().frame(width: 24, height: 24).padding(.top, 2)
                }
            }
            .position(x: cx, y: 211.5)
            Text("\(TG.grouped(channel.subscribers)) subscribers")
                .font(.system(size: 17))
                .foregroundStyle(Color(red: 184 / 255, green: 185 / 255, blue: 187 / 255))
                .position(x: cx, y: 238)
        }
        .frame(width: width, height: ProfileHero.height, alignment: .topLeading)
    }
}

/// Profile hero in the new Telegram look (reference video, measured at 3x): a vertical gradient from #2C2B2D at
/// the top to #171717 behind the buttons, then a soft fade into the page grey that runs under the first card,
/// plus a faint pattern of the Gem icon (mirrored around the avatar).
struct ProfileHero: View {
    static let height: CGFloat = 470            // dark until ~345, fade ends at 470 (first card starts at 374)
    static let edge = Color(red: 0x2C / 255, green: 0x2B / 255, blue: 0x2D / 255)   // top colour, also behind overscroll
    static let centre = CGPoint(x: 196.5, y: 131)   // avatar centre (x is re-centred on wider screens)

    /// dx, dy from the avatar centre, size, white opacity (fades with distance like the original).
    private static let pattern: [(dx: CGFloat, dy: CGFloat, size: CGFloat, alpha: Double)] = [
        (0, -126.7, 17, 0.06), (54, -91, 17, 0.08), (0, -76.7, 20, 0.105), (114.7, -68, 17, 0.066),
        (59.3, -40, 17, 0.08), (158, -4, 17, 0.043), (97.3, -4.5, 18, 0.07), (66, 30, 17, 0.07),
        (115, 56, 17, 0.06), (0, 65.3, 17, 0.06), (82, 126.5, 16, 0.03), (0, 123.5, 16, 0.04),
    ]

    /// y (pt from the top of the screen), grey level — sampled from the video.
    private static let stops: [(y: CGFloat, r: Double, g: Double, b: Double)] = [
        (0, 0x2C, 0x2B, 0x2D), (45, 0x29, 0x29, 0x29), (95, 0x25, 0x25, 0x25), (145, 0x21, 0x21, 0x21),
        (195, 0x1E, 0x1E, 0x1E), (245, 0x1A, 0x1A, 0x1A), (290, 0x17, 0x17, 0x17), (340, 0x17, 0x17, 0x17),
        (349, 0x1C, 0x1C, 0x1C), (357, 0x23, 0x23, 0x23), (366, 0x2F, 0x2F, 0x2F), (374, 0x3F, 0x3E, 0x40),
        (382, 0x55, 0x54, 0x56), (391, 0x72, 0x71, 0x73), (399, 0x8F, 0x8E, 0x92), (408, 0xAB, 0xAA, 0xAE),
        (416, 0xC2, 0xC1, 0xC5), (424, 0xD4, 0xD3, 0xD7), (432, 0xE0, 0xDF, 0xE3), (441, 0xE7, 0xE6, 0xEC),
        (449, 0xEA, 0xE9, 0xEF), (470, 0xEF, 0xEF, 0xF3),
    ]

    var body: some View {
        GeometryReader { geo in
            let cx = geo.size.width / 2
            ZStack {
                LinearGradient(stops: Self.stops.map {
                    .init(color: Color(red: $0.r / 255, green: $0.g / 255, blue: $0.b / 255), location: $0.y / Self.height)
                }, startPoint: .top, endPoint: .bottom)
                ForEach(Self.pattern.indices, id: \.self) { i in
                    let p = Self.pattern[i]
                    ForEach(p.dx == 0 ? [1.0] : [1.0, -1.0], id: \.self) { side in
                        Image("PatternGem")
                            .renderingMode(.template)
                            .resizable()
                            .frame(width: p.size, height: p.size)
                            .foregroundStyle(.white.opacity(p.alpha))
                            .position(x: cx + side * p.dx, y: Self.centre.y + p.dy)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
