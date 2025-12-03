import Foundation
import SwiftData

// Simple data model for one mood log.
@Model
final class MoodEntry {
    var date: Date
    var rating: Int         // 1..5 scale
    var descriptor: String  // one word like "angry", "happy", etc.
    var notes: String?      // optional free text

    // I just store exactly what I need for the tasks (no extras).
    init(date: Date, rating: Int, descriptor: String, notes: String? = nil) {
        self.date = date
        self.rating = rating
        self.descriptor = descriptor
        self.notes = notes
    }
}
