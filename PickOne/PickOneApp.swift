//
//  PickOneApp.swift
//  PickOne
//
//  Created by César González on 19/1/26.
//

import SwiftUI

@main
@MainActor
struct PickOneApp: App {
    private let container: AppContainer?
    @State private var launchIntro = LaunchIntroModel(isEnabled: !AppConfiguration.isUITesting)

    init() {
        container = AppConfiguration.isUnitTesting ? nil : AppContainer()
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                AppRootView(
                    container: container,
                    profileModel: container.viewerProfileViewModel
                )
                .environment(
                    \.homeAccessibilityReductionForUITests,
                    AppConfiguration.usesReducedHomeAccessibilityForUITests
                )
                .overlay {
                    if !launchIntro.isFinished {
                        LaunchIntroView(model: launchIntro)
                            .transition(.opacity)
                    }
                }
                .statusBarHidden(!launchIntro.isFinished)
                .animation(.easeOut(duration: 0.3), value: launchIntro.isFinished)
            }
        }
    }
}

extension EnvironmentValues {
    @Entry var homeAccessibilityReductionForUITests = false
}
