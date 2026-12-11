import Foundation

/// A channel's funding goal, created in the Funding Goal sheet and shown as a card on the channel screen.
struct FundingGoal {
    var title = ""
    var amount: Double = 0                 // in Grams
    var allowsComments = true
    var donors: Donors = .everybody        // who can send money
    var thankYouMessage = ""
    var raised: Double = 0                 // Grams already donated
    var progress: Double { amount > 0 ? min(max(raised / amount, 0), 1) : 0 }
}

enum Donors: String, CaseIterable, Identifiable {
    case everybody = "Everybody"
    case subscribers = "Subscribers"           // only people subscribed to the channel
    var id: Self { self }
}

enum Grams {
    /// Placeholder rate agreed with the designer (1 Gram ≈ $2,15); the recipient gets 98 %.
    /// Replace with the live rate from the backend when it exists.
    static let usdPerGram = 2.15
    static let receiveShare = 0.98

    /// "6,86", "10 238": comma decimals and space grouping, like the screenshots. `fraction` is 0...2 digits.
    static func format(_ value: Double, fraction: Int) -> String {
        formatters[min(max(fraction, 0), 2)].string(from: NSNumber(value: value)) ?? "\(value)"
    }

    /// Whole numbers without decimals ("20"), anything else with two ("20,50").
    static func short(_ value: Double) -> String {
        format(value, fraction: value.rounded() == value ? 0 : 2)
    }

    /// Dollar estimate for an amount of Grams: "~$0" for nothing, otherwise two decimals ("~$43,00").
    static func usd(_ grams: Double) -> String {
        "~$" + format(grams * usdPerGram, fraction: grams == 0 ? 0 : 2)
    }

    private static let formatters: [NumberFormatter] = (0...2).map { (digits: Int) -> NumberFormatter in
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "ru_RU")
        f.groupingSeparator = " "
        f.minimumFractionDigits = digits
        f.maximumFractionDigits = digits
        return f
    }

    static func parse(_ text: String) -> Double {
        let clean = text.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ",", with: ".")
        return Double(clean).map { $0 > 0 ? $0 : 0 } ?? 0
    }
}
