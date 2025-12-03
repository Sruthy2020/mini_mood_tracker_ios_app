import SwiftUI

// MARK: Details Sheet
// Just a simple modal where I let the user type extra notes.
// I keep it intentionally minimal..
struct DetailsSheet: View {
    @Binding var text: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {

                // Small heading so the purpose of this sheet is obvious.
                Text("Add details about your mood")
                    .font(.headline)

                // Multiline text field:
                // - I use .plain + a soft rounded background to match the main screen style.
                // - 4 lines of space so it doesn’t feel crampled.
                TextField("Optional notes...", text: $text, axis: .vertical)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(.systemGray4), lineWidth: 1))
                    .lineLimit(4, reservesSpace: true)
                    .submitLabel(.done) // I prefer “Done” on the keyboard here.

                Spacer() // push content up a bit so the field isn’t glued to the bottom
            }
            .padding(16)
            .navigationTitle("Details")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                // I only add a Close button saving actually happens on the main screen like what is bing said..
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
