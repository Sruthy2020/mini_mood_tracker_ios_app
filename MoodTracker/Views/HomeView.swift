import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var vm = MoodViewModel()

    // I flip this to show either the emoji grid (false) or the saved list (true).
    @State private var showSaved = false

    //cache fetched entries here so the list renders instantly.
    @State private var saved: [MoodEntry] = []

    // I don't use this for UI; it simply arms the long press inside the sequenced gesture.
    @GestureState private var didLongPress = false

    // Not rea;;y needed now, but keeping this for clarity if I want to gate swipe after LP.
    @State private var gestureArmed = false

    // Sheet state for the "Add details" modal.
    @State private var showingDetailsSheet = false

    var body: some View {
        VStack(spacing: 20) {
            // Big title: matches specc
            Text("How would you describe your mood?")
                .font(.system(size: 34, weight: .heavy))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.top, 6)

            // TODAY line + helper. I keep this simple and readable.
            VStack(spacing: 4) {
                Text("TODAY, \(vm.todayLineFormatter.string(from: vm.selectedDate).lowercased())")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(.gray)
                    .kerning(1.0)
                    .textCase(.uppercase)

                Button {
                    // I let the user type either dd-MM-yyyy or HH:mm (24h).
                    vm.isEditingDateManually = true
                } label: {
                    Text("(Tap to change day or time)")
                        .font(.footnote)
                        .foregroundStyle(.gray.opacity(0.65))
                        .underline()
                }
                .buttonStyle(.plain)
            }

            // Inline editor: user hits Return to commit; VM merges into selectedDate.
            if vm.isEditingDateManually {
                TextField("dd-MM-yyyy  OR  HH:mm", text: $vm.manualDateText, onCommit: {
                    vm.applyManualDateEntry()
                })
                .textFieldStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemGray6)))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(.systemGray3), lineWidth: 1))
                .keyboardType(.numbersAndPunctuation)
                .padding(.horizontal)
            }

            // Rating 1..5 as colored circles. Labels under 1/3/5 match the mock.
            HStack(spacing: 22) {
                ForEach(1...5, id: \.self) { n in
                    Button {
                        vm.selectedRating = n
                    } label: {
                        VStack(spacing: 6) {
                            Circle()
                                .fill(colorFor(n))
                                .frame(width: 48, height: 48)
                                .overlay(Text("\(n)").font(.headline).foregroundStyle(.white))
                                .shadow(color: .black.opacity(0.08), radius: 3, x: 0, y: 2)
                                .overlay(
                                    Circle()
                                        .stroke(vm.selectedRating == n ? Color.black : Color.clear, lineWidth: 2)
                                )
                            Text(labelFor(n))
                                .font(.caption)
                                .foregroundStyle(.primary)
                                .frame(height: 12)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 2)

            // Middle area: shows grid by default; switches to saved list after the custom gesture.
            ZStack {
                descriptorGrid
                    .opacity(showSaved ? 0 : 1)
                    .disabled(showSaved) // don’t allow interacting when the list is shown
                    .contentShape(Rectangle())

                if showSaved {
                    savedList
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            // Let the List expand; without this it can look "blank".
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            // I deliberately keep container free of competing gestures here
            // to avoid stealing taps from the grid buttons.
            .animation(.easeInOut, value: showSaved)

            Spacer(minLength: 8)

            // Bottom buttons: one opens details modal, one saves to SwiftData.
            HStack(spacing: 16) {
                Button("ADD DETAILS") { showingDetailsSheet = true }
                    .buttonStyle(PrimaryButtonStyle())

                Button("SAVE & GO") { vm.save(using: modelContext) }
                    .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal)
            .padding(.bottom, 16)
        }
        // I show the details modal as a simple sheet with a text field (see DetailsSheet).
        .sheet(isPresented: $showingDetailsSheet) { DetailsSheet(text: $vm.detailsText) }

        // Success alert after a save.
        .alert("Success", isPresented: $vm.showSuccess, actions: {
            Button("OK", role: .cancel) { }
        }, message: {
            Text("Your mood has been logged.")
        })

        // Error alert for validation issues (rating/descriptor/future date).
        .alert("Oops", isPresented: .constant(vm.errorMessage != nil), actions: {
            Button("OK", role: .cancel) { vm.errorMessage = nil }
        }, message: {
            Text(vm.errorMessage ?? "")
        })
        .padding(.horizontal, 14)
        .background(Color.white)
    }

    // MARK: - Descriptor Grid
    private var descriptorGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

        return LazyVGrid(columns: cols, spacing: 12) {
            ForEach(vm.descriptors, id: \.self) { name in
                Button {
                    // I store the selection in the VM so validation can use it.
                    vm.selectedDescriptor = name
                } label: {
                    HStack(spacing: 12) {
                        Image(name) // asset name == descriptor string
                            .resizable().scaledToFit()
                            .frame(width: 28, height: 28)
                        Text(name.capitalized)
                            .font(.system(size: 18, weight: .regular))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(.systemBackground))
                            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(vm.selectedDescriptor == name ? .black : Color(.systemGray4),
                                    lineWidth: vm.selectedDescriptor == name ? 2 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
        .contentShape(Rectangle()) // whole grid area is hittable
        // CUSTOM GESTURE (Task 4):
        // I attach a sequenced gesture here so taps still work on buttons.
        // Long press (0.5s) then left-swipe shows the saved list view.
        .highPriorityGesture(longPressThenSwipeLeft, including: .all)
    }

    // MARK: - Saved List
    private var savedList: some View {
        Group {
            if saved.isEmpty {
                // Friendly empty state so the area doesn’t look broken.
                VStack(spacing: 10) {
                    Text("No moods saved yet")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text("Tap “SAVE & GO” after selecting rating + descriptor.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .padding()
            } else {
                // Using @Model identity is fine; no explicit id needed.
                List(saved) { e in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(vm.storageFriendlyFormatter.string(from: e.date))")
                            .font(.subheadline).foregroundStyle(.secondary)
                        Text("Rating: \(e.rating)  •  \(e.descriptor.capitalized)")
                            .font(.headline)
                        if let notes = e.notes, !notes.isEmpty {
                            Text(notes).font(.body)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .listStyle(.plain)
                .id(showSaved) // helps the list rebuild cleanly on toggle
            }
        }
        // I refresh data when this view appears or when we toggle to it.
        .onAppear { saved = vm.fetchAll(using: modelContext) }
        .onChange(of: showSaved) { newValue in
            if newValue { saved = vm.fetchAll(using: modelContext) }
        }
        // Swipe right anywhere on the list to go back to the grid.
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20).onEnded { drag in
                if showSaved, drag.translation.width > 30 {
                    withAnimation(.easeInOut) { showSaved = false }
                }
            }
        )
    }

    // MARK: - Sequenced Gesture (LONG PRESS then LEFT SWIPE)
    private var longPressThenSwipeLeft: some Gesture {
        // I keep this tiny: long press arms it, left drag triggers the switch.
        let longPress = LongPressGesture(minimumDuration: 0.5)

        return longPress
            .sequenced(before: DragGesture(minimumDistance: 20, coordinateSpace: .local))
            .onEnded { value in
                switch value {
                case .second(true, let drag?):
                    // Only consider it a "left swipe" if X moved left enough.
                    if drag.translation.width < -30 {
                        saved = vm.fetchAll(using: modelContext)
                        withAnimation(.easeInOut) { showSaved = true }
                    }
                default:
                    break
                }
            }
    }

    // MARK: - Helpers
    private func colorFor(_ n: Int) -> Color {
        // I picked these to visually match the spec.. didn't got enough time to put it in the assets..
        switch n {
        case 1: return Color(red: 232/255, green: 81/255, blue: 70/255)
        case 2: return Color(red: 242/255, green: 147/255, blue: 76/255)
        case 3: return Color(red: 246/255, green: 199/255, blue: 80/255)
        case 4: return Color(red: 110/255, green: 194/255, blue: 214/255)
        default: return Color(red: 77/255, green: 118/255, blue: 203/255)
        }
    }

    private func labelFor(_ n: Int) -> String {
        switch n {
        case 1: return "terrible"
        case 3: return "ok"
        case 5: return "great"
        default: return ""
        }
    }
}

// MARK: - Button Style 
private struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(red: 219/255, green: 94/255, blue: 86/255))
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.88 : 1.0)
    }
}
