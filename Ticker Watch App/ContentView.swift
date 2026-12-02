//
//  ContentView.swift
//  Ticker Watch App
//
//  Created by Steve Roe on 6/30/24.
//

import SwiftUI

struct ContentView: View {
    let imageFontSize: CGFloat = 36

    var body: some View {
        // Scrolls, because the idle screen's stacked buttons are taller than the watch screen.
        ScrollView {
            CoreContentView(imageFontSize: imageFontSize)
        }
    }
}

#Preview {
    ContentView()
        .environment(ActivitySession(host: PreviewRuntimeHost()))
}
