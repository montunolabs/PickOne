import SwiftUI

/// A full-screen explanation with one main action and, at most, a quieter one.
@MainActor
struct EmptyStateView: View {
    let title: String
    let message: String
    var systemImage = "film"
    let actionTitle: LocalizedStringKey?
    let action: (() -> Void)?
    var secondaryAction: SecondaryAction?

    struct SecondaryAction {
        let title: LocalizedStringKey
        var role: ButtonRole?
        let perform: () -> Void
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 14) {
                    Image(systemName: systemImage)
                        .font(.title)
                        .foregroundStyle(.tint)
                        .frame(width: 76, height: 76)
                        .background(Color(.secondarySystemGroupedBackground), in: .circle)
                        .accessibilityHidden(true)
                    VStack(spacing: 10) {
                        Text(verbatim: title)
                            .font(.system(.title2, design: .serif, weight: .semibold))
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: message)
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)
                    .accessibilityElement(children: .combine)

                    if let actionTitle, let action {
                        Button(action: action) {
                            Text(actionTitle).font(.headline).frame(maxWidth: .infinity)
                        }
                        .primaryAction()
                        .padding(.top, 8)
                    }
                    if let secondaryAction {
                        Button(role: secondaryAction.role, action: secondaryAction.perform) {
                            Text(secondaryAction.title)
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                }
                .padding(32)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}
