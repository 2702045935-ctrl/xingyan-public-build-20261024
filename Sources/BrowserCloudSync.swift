import Foundation

struct BrowserCloudEntry: Codable, Equatable {
    var title: String
    var url: String
    var at: Double
}

struct BrowserCloudSnapshot: Codable, Equatable {
    var history: [BrowserCloudEntry]
    var bookmarks: [BrowserCloudEntry]
    var updatedAt: Double
}
