import Foundation

/// One entry of the Gram Balance history: money that came in (green, "+") or was withdrawn (red, "-").
/// Plain data, no UI: fill it from the backend later.
struct GramTransaction: Identifiable, Hashable {
    enum Kind: Hashable { case incoming, outgoing }

    let id: UUID
    var title: String          // who sent the money, or what the withdrawal was (shown in bold)
    var date: Date
    var amount: Double         // Grams, always positive; `kind` decides the sign and colour
    var kind: Kind
    var colorSeed: Int? = nil  // optional fixed avatar colour (0...3); by default it follows the title
    var comment: String? = nil // text the sender wrote with the Grams (emoji allowed); shown in a grey field

    init(id: UUID = UUID(), title: String, date: Date, amount: Double, kind: Kind, colorSeed: Int? = nil, comment: String? = nil) {
        self.id = id; self.title = title; self.date = date; self.amount = amount; self.kind = kind; self.colorSeed = colorSeed
        self.comment = comment
    }
}

/// Bare components with placeholder text, one per gradient, money in and out (same as the web preview's
/// "Sample transactions" button).
extension GramTransaction {
    static let sampleComments: [Int: String] = [   // sample comments to show the grey field
        0: "Love this channel, keep it up! 🐸",
        2: "Pepe is the best thing in my feed every morning. A little support for the next posts 💙",
    ]

    static let samples: [GramTransaction] = (0..<12).map {
        GramTransaction(title: "Title", date: .now, amount: 0, kind: $0 % 2 == 0 ? .incoming : .outgoing, colorSeed: $0 % 4,
                        comment: sampleComments[$0])
    }
}
