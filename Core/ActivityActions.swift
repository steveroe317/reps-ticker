//
//  ActivityActions.swift
//  Ticker
//

import SwiftUI

/// The running activity's buttons, laid out by the enclosing stack: Pause or Resume when the
/// activity can be paused, Stop, and Rest during reps.
struct ActivityActions: View {
    @Environment(ActivitySession.self) private var session

    var body: some View {
        if session.canPause {
            if session.isPaused {
                Button("Resume") {
                    session.resume()
                }
            } else {
                Button("Pause") {
                    session.pause()
                }
            }
        }
        Button("Stop") {
            session.stop()
        }
        if session.activity == .reps {
            Button("Rest") {
                session.startRest()
            }
        }
    }
}
