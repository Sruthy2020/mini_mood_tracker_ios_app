# MoodTracker (Assessment 3)

Sruthy Ramesh (s3988110)

This is my implementation for the timed assessment. I used SwiftUI + SwiftData with a simple MVVM split:

* MoodEntry.swift : tiny SwiftData model.
* MoodViewModel.swift : UI state, parsing, and validation (kept small).
* HomeView.swift : the screen in the brief (rating 1–5, single descriptor, details sheet).
* DetailsSheet.swift : simple modal for optional notes.
* MoodEntryTests.swift : one in memory SwiftData test that saves and fetches, plus a negative case.

## Notes on sources & AI usage
* I relied on my own code and course materials.
* I used external references only for icons (flaticon.com) and general Apple docs (SwiftUI/SwiftData APIs).
* I used an AI assistant only as a debugging helper (gesture conflicts, layout quirks, blank list issue)*  The final code was written, simplified, and commented by me to fit the brief and avoid over-engineering.

## How to run
* Xcode 16 / iOS 18 SDK (or current).
* Open the project and run the MoodTracker app target.
* The app uses SwiftData with a default on device store.
* Unit tests: ⌘U to run MoodEntryTests (it uses an in-memory container).

## How to use
* “TODAY” shows the current time; tap “(Tap to change day or time)” to type dd-MM-yyyy or HH:mm (24h). Future entries are rejected.
* Pick a rating (1–5) and one descriptor (required).
* Tap ADD DETAILS to enter optional notes.
* Tap SAVE & GO to persist and see a success alert.

## Custom gesture (Task 4)

The custom sequenced gesture (“long-press then swipe left”) is implemented directly on the descriptor grid inside HomeView.swift, using a LongPressGesture sequenced before a DragGesture. When the gesture completes, the app switches to a list of saved entries.

To go back, swipe right on the saved list.

I originally struggled with gestures interfering with normal button taps and with the list rendering blank (due to layout space). After experimenting, I moved the gesture to only the grid view and added a frame to ensure the list receives enough space. This kept the solution readable and within the exact requirement. 