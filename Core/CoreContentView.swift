//
//  CoreContentView.swift
//  Ticker
//
//  Created by Steve Roe on 7/1/24.
//

import SwiftUI

/// Common exercise counter view used by iPad, iPhone, and watch apps.
///
/// Shows the idle screen, or `ActivityView` while an activity runs. Forwards the Start and Stop
/// intents to the session in either state.
struct CoreContentView: View {
    @Environment(ActivitySession.self) private var session
    @State private var intentMessages = IntentMessages.shared
    /// Point size of the exercise symbol. Fixed rather than Dynamic Type, because the symbol is
    /// a graphic, not text.
    let imageFontSize: CGFloat

    var body: some View {
        VStack {
            Image(systemName: "figure.core.training")
                .font(.system(size: imageFontSize))
                .imageScale(.large)
                .foregroundStyle(.blue)
                .padding(.bottom)
            if session.isActive {
                ActivityView()
            } else {
                Text("Exercise Timer")
                    .padding()
                Text("Last Reps: \(session.lastReps)")
                    .padding(.bottom)
                // In a row where it fits (iPhone, iPad); stacked where it doesn't (watch, large
                // Dynamic Type sizes).
                ViewThatFits(in: .horizontal) {
                    HStack {
                        IdleActions()
                    }
                    VStack {
                        IdleActions()
                    }
                }
                // Bordered, so side-by-side buttons don't read as one label on iOS.
                .buttonStyle(.bordered)
            }
        }
        .onChange(of: intentMessages.startCounting) {
            session.startReps()
        }
        .onChange(of: intentMessages.stopCounting) {
            session.stop()
        }
    }
}

#Preview {
    CoreContentView(imageFontSize: 90)
        .environment(ActivitySession(host: PreviewRuntimeHost()))
}
