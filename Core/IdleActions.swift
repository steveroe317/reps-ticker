//
//  IdleActions.swift
//  Ticker
//

import SwiftUI

/// The idle screen's Start, Rest, and Hold buttons, laid out by the enclosing stack.
struct IdleActions: View {
    @Environment(ActivitySession.self) private var session

    var body: some View {
        Button("Start") {
            session.startReps()
        }
        Button("Rest") {
            session.startRest()
        }
        HoldButton()
    }
}
