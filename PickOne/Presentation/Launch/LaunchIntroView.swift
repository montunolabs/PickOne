import SwiftUI

/// Continues the static launch screen: the third door lights up and its light
/// falls towards the viewer.
@MainActor
struct LaunchIntroView: View {
    let model: LaunchIntroModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverRunning

    // The system centers `LaunchDoors` on the launch screen, so these match
    // that artwork and keep the doors still when this view takes over.
    private let doorsSize = CGSize(width: 264, height: 165)
    private let doorWidth: CGFloat = 60
    private let nameSpacing: CGFloat = 44

    var body: some View {
        GeometryReader { proxy in
            let floorTop = (proxy.size.height + doorsSize.height) / 2

            ZStack {
                Color(.launchWall)

                floor(height: proxy.size.height - floorTop)
                    .frame(maxHeight: .infinity, alignment: .bottom)

                Image(.launchDoors)
                    .overlay(alignment: .trailing) {
                        Color(red: 1, green: 0.886, blue: 0.682)
                            .frame(width: doorWidth)
                            .opacity(model.step >= .doorLit ? 1 : 0)
                            .animation(.easeOut(duration: 0.2), value: model.step)
                    }
                    .overlay(alignment: .top) {
                        Image(.launchWordmark)
                            .resizable()
                            .scaledToFit()
                            .frame(width: doorsSize.width)
                            .alignmentGuide(.top) { $0[.bottom] + nameSpacing }
                            .opacity(model.step >= .nameShown ? 1 : 0)
                            .animation(.easeOut(duration: 0.25), value: model.step)
                    }
            }
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .onTapGesture(perform: model.skip)
        .accessibilityHidden(true)
        .onAppear {
            model.start(
                reduceMotion: reduceMotion,
                isVoiceOverRunning: isVoiceOverRunning
            )
        }
    }

    private func floor(height: CGFloat) -> some View {
        let isLit = model.step >= .lightOnFloor

        return Color(red: 0.204, green: 0.063, blue: 0.11)
            .overlay {
                FloorLight(
                    doorTrailingOffset: doorsSize.width / 2,
                    doorWidth: doorWidth,
                    reach: isLit ? 1 : 0
                )
                .fill(Color(red: 0.969, green: 0.627, blue: 0.447))
                .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: isLit)
            }
            .frame(height: height)
            .opacity(isLit ? 1 : 0)
            .animation(.easeOut(duration: 0.2), value: isLit)
    }
}

/// The light from the open door, widening as it comes closer.
private struct FloorLight: Shape {
    let doorTrailingOffset: CGFloat
    let doorWidth: CGFloat
    var reach: CGFloat

    var animatableData: CGFloat {
        get { reach }
        set { reach = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let trailing = rect.midX + doorTrailingOffset
        let leading = trailing - doorWidth
        let depth = rect.height * reach

        return Path { path in
            path.move(to: CGPoint(x: leading, y: rect.minY))
            path.addLine(to: CGPoint(x: trailing, y: rect.minY))
            path.addLine(to: CGPoint(x: trailing - depth * 0.36, y: rect.minY + depth))
            path.addLine(to: CGPoint(x: leading - depth * 0.81, y: rect.minY + depth))
            path.closeSubpath()
        }
    }
}

#Preview {
    LaunchIntroView(model: LaunchIntroModel())
}
