//
//  ActivityView.swift
//  Ticker
//
//  Created by Steve Roe on 7/11/24.
//

import SwiftUI

/// The screen for a running activity.
///
/// Shows the activity's label and detail, a Stop button, and, during reps, a Rest button that
/// ends the set and starts a rest.
struct ActivityView: View {
    @Environment(ActivitySession.self) private var session

    var body: some View {
        VStack {
            Text(session.label)
                .padding()
            Text(session.detail)
                .monospacedDigit()
                .padding(.bottom)
            HStack {
                Button("Stop") {
                    session.stop()
                }
                if session.activity == .reps {
                    Button("Rest") {
                        session.startRest()
                    }
                }
            }
            // Bordered, so side-by-side buttons don't read as one label on iOS.
            .buttonStyle(.bordered)
        }
    }
}

#Preview("Reps") {
    @Previewable @State var session = ActivitySession(host: PreviewRuntimeHost())
    ActivityView()
        .environment(session)
        .onAppear { session.startReps() }
}

#Preview("Rest") {
    @Previewable @State var session = ActivitySession(host: PreviewRuntimeHost())
    ActivityView()
        .environment(session)
        .onAppear { session.startRest() }
}
