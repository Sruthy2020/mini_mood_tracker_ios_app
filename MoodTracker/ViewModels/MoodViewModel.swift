import Foundation
import SwiftData

// ViewModel: I keep all transient UI state here + small validation/parsing.
// No networking, no services, no extra layers..

@MainActor
final class MoodViewModel: ObservableObject {

    //State bound to the View
    @Published var selectedDate: Date = Date()          // shows on "TODAY"
    @Published var selectedRating: Int? = nil           // user picks 1..5
    @Published var selectedDescriptor: String? = nil    // single emoji row
    @Published var detailsText: String = ""             // from details sheet

    // I toggle this when the user taps "(Tap to change day or time)".
    @Published var isEditingDateManually = false
    
    // I accept either "dd-MM-yyyy" or "HH:mm" (24h) as per the spec.
    @Published var manualDateText = ""

    // UI feedback hooks for alerts (success / error).
    @Published var showSuccess = false
    @Published var errorMessage: String? = nil

    //the descriptors to match my Assets names.
    let descriptors: [String] = ["angry","blah","content","happy","hopeful","stressed","super","worried"]

    //Formatters I use in the UI and list
    private let dayFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE"
        return f
    }()

    let todayLineFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a" // "4:43 PM" on the TODAY line
        return f
    }()

    let storageFriendlyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd-MM-yyyy HH:mm" // used in the saved list
        return f
    }()

    // User can type either a date or a time; I merge it into selectedDate.
    // Rule: must not end up in the future (as per the brief).
    func applyManualDateEntry() {
        let trimmed = manualDateText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            isEditingDateManually = false
            return
        }

        let dateOnly = DateFormatter(); dateOnly.dateFormat = "dd-MM-yyyy"
        let timeOnly = DateFormatter(); timeOnly.dateFormat = "HH:mm"

        // If user typed a date, I replace only the Y-M-D.
        if let d = dateOnly.date(from: trimmed) {
            if let merged = Calendar.current.date(
                bySettingHour: Calendar.current.component(.hour, from: selectedDate),
                minute:      Calendar.current.component(.minute, from: selectedDate),
                second: 0, of: d
            ) {
                guard merged <= Date() else { errorMessage = "Date/time cannot be in the future."; return }
                selectedDate = merged
                isEditingDateManually = false
                manualDateText = ""
                return
            }
        }

        // If user typed a time, I replace only the H:M on the current date.
        if let t = timeOnly.date(from: trimmed) {
            let comps = Calendar.current.dateComponents([.hour,.minute], from: t)
            if let merged = Calendar.current.date(
                bySettingHour: comps.hour ?? 0, minute: comps.minute ?? 0,
                second: 0, of: selectedDate
            ) {
                guard merged <= Date() else { errorMessage = "Date/time cannot be in the future."; return }
                selectedDate = merged
                isEditingDateManually = false
                manualDateText = ""
                return
            }
        }

        // If input didn't match either format, I guide the user.
        errorMessage = "Enter date as dd-MM-yyyy or time as HH:mm (24 hour)."
    }

    // I validate compulsory fields before saving (rating + descriptor + not future).
    private func validateBeforeSave() -> Bool {
        guard let rating = selectedRating, (1...5).contains(rating) else {
            errorMessage = "Please select a mood rating (1–5)."
            return false
        }
        guard let desc = selectedDescriptor, !desc.isEmpty else {
            errorMessage = "Please choose one mood descriptor."
            return false
        }
        guard selectedDate <= Date() else {
            errorMessage = "Date/time cannot be in the future."
            return false
        }
        errorMessage = nil
        return true
    }

    // Minimal persistence: insert and save. I reset transient fields after success.
    func save(using context: ModelContext) {
        guard validateBeforeSave(),
              let rating = selectedRating,
              let desc = selectedDescriptor else { return }

        let entry = MoodEntry(date: selectedDate,
                              rating: rating,
                              descriptor: desc,
                              notes: detailsText.isEmpty ? nil : detailsText)
        context.insert(entry)

        do {
            try context.save()
            showSuccess = true
            // I keep the date as is so logging multiple entries is quicker.
            selectedRating = nil
            selectedDescriptor = nil
            detailsText = ""
        } catch {
            errorMessage = "Failed to save: \(error.localizedDescription)"
        }
    }

    // I use this to populate the list after the custom gesture fires.
    func fetchAll(using context: ModelContext) -> [MoodEntry] {
        let descriptor = FetchDescriptor<MoodEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        return (try? context.fetch(descriptor)) ?? []
    }
}
