import SwiftUI

@MainActor
struct FirstOnboardingView: View {
    @Bindable var model: ViewerProfileViewModel
    let streamingServicesModel: StreamingServicesViewModel
    let imagePipeline: ImagePipeline
    @State private var confirmsStartOver = false

    var body: some View {
        NavigationStack {
            Group {
                if model.isResolvingCalibrationCatalog {
                    CalibrationCatalogLoadingView()
                } else if let draft = model.firstDraft, draft.step == .services {
                    StreamingServiceSelectionView(
                        model: streamingServicesModel,
                        region: draft.region,
                        selectedServices: draft.selectedServices,
                        isSaving: model.isSaving,
                        imagePipeline: imagePipeline,
                        selectRegion: { region in
                            Task { await model.selectFirstOnboardingRegion(region) }
                        },
                        toggle: { service in
                            Task { await model.toggleFirstOnboardingService(service) }
                        },
                        continueAction: {
                            Task { await model.continueFromServices() }
                        }
                    )
                } else {
                    CalibrationFlowView(
                        model: model,
                        mode: .firstOnboarding,
                        imagePipeline: imagePipeline
                    )
                }
            }
            .toolbar {
                if model.firstDraft?.step != .services {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Start over") {
                            confirmsStartOver = true
                        }
                        .confirmationDialog(
                            "Start onboarding over?",
                            isPresented: $confirmsStartOver,
                            titleVisibility: .visible
                        ) {
                            Button("Start over", role: .destructive) {
                                Task { await model.resetDraft() }
                            }
                            Button("Cancel", role: .cancel) {}
                        } message: {
                            Text("This clears only your saved onboarding progress.")
                        }
                    }
                }
            }
        }
    }
}

@MainActor
struct CalibrationCatalogLoadingView: View {
    var body: some View {
        ProgressView("Preparing your calibration…")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
