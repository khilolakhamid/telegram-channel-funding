import SwiftUI
import Lottie

/// The Gram icon: the Goal Amount field sticker (DiamondField), playing like in the field.
/// Used wherever an amount is in Grams.
struct GemIcon: View {
    let size: CGFloat
    var body: some View {
        LottieView(animation: .named("DiamondField"))
            .looping()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
