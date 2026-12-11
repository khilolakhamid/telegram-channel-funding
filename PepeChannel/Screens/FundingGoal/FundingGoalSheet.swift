//
//  FundingGoalSheet.swift
//  PepeChannel
//
//  "Funding Goal" bottom sheet, opened from the channel's "more" menu.
//  Style follows the Telegram iOS 26 grouped sheets; the web preview mirrors the same numbers.
//

import SwiftUI
import Lottie

struct FundingGoalSheet: View {
    var onCreate: (FundingGoal) -> Void = { _ in }
    var onThankYouNote: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var goal = FundingGoal()
    @State private var amountText = ""
    @FocusState private var focused: Field?

    private enum Field { case title, amount }

    private var amount: Double { Grams.parse(amountText) }
    private var canCreate: Bool { amount > 0 && !goal.title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                FieldCard {
                    TextField("Your Goal", text: $goal.title, axis: .vertical)
                        .lineLimit(1...4)
                        .focused($focused, equals: .title)
                        .submitLabel(.next)
                }
                .padding(.top, 20)                             // air between the sheet title and the first field
                SectionFooter("Describe your goal so subscribers know what their donations will be used for.")

                SectionHeader("Goal amount")
                FieldCard(leading: 46) {
                    TextField("Enter Amount", text: $amountText)
                        .keyboardType(.decimalPad)
                        .focused($focused, equals: .amount)
                        .onChange(of: amountText) { _, new in
                            let filtered = new.filter { "0123456789.,".contains($0) }
                            if filtered != new { amountText = filtered }
                            goal.amount = Grams.parse(filtered)
                        }
                }
                .overlay(alignment: .leading) {
                    LottieView(animation: .named("DiamondField"))   // the Gram icon
                        .looping()
                        .frame(width: 20, height: 20)
                        .padding(.leading, 33)                 // 16 card inset + 17
                        .allowsHitTesting(false)
                }
                receiveFooter

                ToggleCard(title: "Allow Comments", isOn: $goal.allowsComments)
                    .padding(.top, 25)
                SectionFooter("Allow subscribers to leave a comment when they send a donation.")

                SectionHeader("Who can send money")
                CheckmarkList(selection: $goal.donors)

                ThankYouNoteRow(isOn: !goal.thankYouMessage.isEmpty) {
                    onThankYouNote()                     // next screen: write the note once, sent after every donation
                }
                .padding(.top, 25)

                Color.clear.frame(height: 120)                // room under the floating button
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(red: 239 / 255, green: 239 / 255, blue: 244 / 255))   // #EFEFF4
        .overlay(alignment: .bottom) { createButton }
        .presentationDetents([.large])
        .presentationCornerRadius(40)
        .presentationDragIndicator(.hidden)
    }

    // MARK: Parts

    private var header: some View {
        ZStack(alignment: .top) {
            Text("Funding Goal")
                .font(.system(size: 17, weight: .semibold))
                .alignmentGuide(.top) { $0[.firstTextBaseline] - 44 }   // baseline 44 pt below the sheet top
                .frame(maxWidth: .infinity)
                .allowsHitTesting(false)                // never steal taps from the close button
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.black)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.92)))
                        .overlay(Circle().strokeBorder(.black.opacity(0.12), lineWidth: 1 / 3))
                        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                }
                .buttonStyle(.plain)
                .padding(.leading, 15.3)
                .padding(.top, 16)
                Spacer()
            }
        }
        .frame(height: 61, alignment: .top)
    }

    private var receiveFooter: some View {
        HStack(alignment: .firstTextBaseline) {
            if amount > 0 {
                let received = amount * Grams.receiveShare
                let digits = received.rounded() == received ? 0 : 2
                (Text("You will receive ") + Text("\(Grams.format(received, fraction: digits)) Grams").fontWeight(.semibold) + Text("."))
                Spacer(minLength: 12)
                Text(Grams.usd(amount))
            } else {
                Text("You will receive ") + Text("98%").fontWeight(.semibold) + Text(".")
                Spacer(minLength: 0)
            }
        }
        .font(.system(size: 15))
        .foregroundStyle(SectionFooter.color)
        .padding(.horizontal, 32)
        .padding(.top, 7)
    }

    private var createButton: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                stops: [
                    .init(color: Color(red: 239 / 255, green: 239 / 255, blue: 244 / 255).opacity(0), location: 0),
                    .init(color: Color(red: 239 / 255, green: 239 / 255, blue: 244 / 255), location: 0.45),
                    .init(color: Color(red: 247 / 255, green: 247 / 255, blue: 249 / 255), location: 1),
                ],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 120)
            .allowsHitTesting(false)

            Button {
                onCreate(goal)
                dismiss()
            } label: {
                Text("Create Goal")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white.opacity(canCreate ? 1 : 0.6))
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(TG.blue, in: Capsule())
                    .shadow(color: TG.blue.opacity(0.25), radius: 12, y: 8)
            }
            .buttonStyle(.plain)
            .disabled(!canCreate)
            .padding(.horizontal, 30)
            .padding(.bottom, 8)                       // + home-indicator safe area ≈ 30 pt from the screen edge
        }
        .ignoresSafeArea(.keyboard)
    }
}

#Preview("Funding Goal sheet") {
    Color.black.ignoresSafeArea()
        .sheet(isPresented: .constant(true)) { FundingGoalSheet() }
}
