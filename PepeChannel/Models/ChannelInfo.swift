import Foundation

/// What the channel info screen shows. Sample values for the "Pepe" channel; fill from the backend later.
struct ChannelInfo {
    var name = "Pepe"
    var isVerified = true
    var subscribers = 10_238
    var shareLink = "https://t.me/pepe"
    var about = "The GOAT of frogs"
    var administrators = 1
    /// Posts tab: one entry per post. View counts are placeholders; a photo is an asset name (nil = grey tile).
    var postViews = ["8,2K"]
    var postPhotos: [String?] = ["Post1"]
}
