import SwiftUI

/// Lets users warn others about an unsafe area (proposed solution, section 2.8).
struct ReportUnsafeAreaView: View {
    enum LocationChoice: Hashable {
        case myLocation
        case mapCentre
    }

    let userLocation: Coordinate?
    let mapCenter: Coordinate
    let onSubmit: (String, String, Coordinate) async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var details = ""
    @State private var locationChoice: LocationChoice = .mapCentre
    @State private var isSubmitting = false

    private var selectedCoordinate: Coordinate {
        switch locationChoice {
        case .myLocation: userLocation ?? mapCenter
        case .mapCentre: mapCenter
        }
    }

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSubmitting
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("What's happening?") {
                    TextField("Short title, e.g. Shelling near bridge", text: $title)
                    TextField("Details (optional)", text: $details, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    Picker("Location", selection: $locationChoice) {
                        if userLocation != nil {
                            Text("My location").tag(LocationChoice.myLocation)
                        }
                        Text("Centre of map").tag(LocationChoice.mapCentre)
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Location")
                } footer: {
                    Text("Reports are shared with everyone using Together. Don't include personal details.")
                }
            }
            .navigationTitle("Report Unsafe Area")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSubmitting {
                        ProgressView()
                    } else {
                        Button("Report", action: submit)
                            .disabled(!canSubmit)
                    }
                }
            }
        }
        .onAppear {
            if userLocation != nil {
                locationChoice = .myLocation
            }
        }
        .interactiveDismissDisabled(isSubmitting)
    }

    private func submit() {
        isSubmitting = true
        Task {
            let succeeded = await onSubmit(title, details, selectedCoordinate)
            isSubmitting = false
            if succeeded {
                dismiss()
            }
        }
    }
}

#Preview {
    ReportUnsafeAreaView(
        userLocation: Coordinate(latitude: 49.84, longitude: 24.03),
        mapCenter: Coordinate(latitude: 48.8, longitude: 31.2)
    ) { _, _, _ in true }
}
