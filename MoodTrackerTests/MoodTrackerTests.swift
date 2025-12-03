//
//  MoodEntryTests.swift
//  MoodTrackerTests
//
//  I wrote ONE focused test (as required).
//  - Uses an in memory SwiftData container (no real DB).
//  - Saves a valid entry via the ViewModel and fetches it back.
//  - Tries to save a future dated entry and expects it to be rejected.
//  I kept it small and just kept what is needed..
//

import XCTest
import SwiftData
@testable import MoodTracker

final class MoodEntryTests: XCTestCase {

    // ModelContext is main actor bound, so I mark the test @MainActor.
    @MainActor
    func test_SaveAndFetch_InMemoryData() throws {
        
        //In memory SwiftData container -> safe for tests, no disk writes.
        let schema = Schema([MoodEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: config)
        let context = container.mainContext

        //I go through the real ViewModel to exercise validation.
        let vm = MoodViewModel()
        vm.selectedDate = Date().addingTimeInterval(-3600)  // one hour ago ->  valid
        vm.selectedRating = 4
        vm.selectedDescriptor = "happy"
        vm.detailsText = "Post-run endorphins!"

        vm.save(using: context)

        var fetched = try context.fetch(FetchDescriptor<MoodEntry>())
        XCTAssertEqual(fetched.count, 1, "I expect exactly one entry after a valid save.")

        guard let first = fetched.first else {
            return XCTFail("Expected one MoodEntry, got none.")
        }
        XCTAssertEqual(first.rating, 4)
        XCTAssertEqual(first.descriptor, "happy")
        XCTAssertEqual(first.notes, "Post-run endorphins!")
        XCTAssertLessThanOrEqual(first.date, Date(), "Saved date must not be in the future.")

        //Negative path: I try to save a future date (should be rejected)...
        let vmFuture = MoodViewModel()
        vmFuture.selectedDate = Date().addingTimeInterval(60 * 60) // +1h -> invalid per spec for task 2
        vmFuture.selectedRating = 3
        vmFuture.selectedDescriptor = "content"
        vmFuture.detailsText = "This should NOT be saved."
        vmFuture.save(using: context)

        fetched = try context.fetch(FetchDescriptor<MoodEntry>())
        XCTAssertEqual(fetched.count, 1, "Invalid future-date entry must not be inserted.")
        XCTAssertNotNil(vmFuture.errorMessage, "ViewModel should report an error for future date.")
    }
}
