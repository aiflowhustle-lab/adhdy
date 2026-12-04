import SwiftUI

struct AddHabitSheet: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var section: DaySection = .morning

    var body: some View {
        NavigationStack {
            Form {
                TextField("New habit", text: $title)
                Picker("Time of day", selection: $section) {
                    ForEach(DaySection.allCases) { s in
                        Text(s.rawValue).tag(s)
                    }
                }
            }
            .navigationTitle("Add a habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let trimmed = title.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        store.add(title: trimmed, section: section)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .tint(Theme.sky)
        .presentationDetents([.medium])
    }
}
