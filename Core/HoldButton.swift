//
//  HoldButton.swift
//  Ticker
//

import SwiftUI

/// Starts a stretch routine after asking how long to hold each side.
///
/// A confirmation dialog rather than a `Menu`, because `Menu` is unavailable on watchOS.
struct HoldButton: View {
    @Environment(ActivitySession.self) private var session
    @State private var isChoosingHold = false

    var body: some View {
        Button("Hold") {
            isChoosingHold = true
        }
        .confirmationDialog(
            "Hold each side for",
            isPresented: $isChoosingHold,
            titleVisibility: .visible
        ) {
            ForEach(StretchHold.allCases) { hold in
                Button(Duration.seconds(hold.seconds).formatted(.units(width: .wide))) {
                    session.startStretch(hold: hold)
                }
            }
        }
    }
}

#Preview {
    HoldButton()
        .environment(ActivitySession(host: PreviewRuntimeHost()))
}
