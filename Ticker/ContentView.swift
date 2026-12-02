//
//  ContentView.swift
//  Ticker
//
//  Created by Steve Roe on 6/30/24.
//

import SwiftUI

struct ContentView: View {
    let imageFontSize: CGFloat = 90

    var body: some View {
        ZStack {
            Color.brown.opacity(0.5).ignoresSafeArea()
            // Large, to be readable from the floor; still follows Dynamic Type.
            CoreContentView(imageFontSize: imageFontSize)
                .font(.largeTitle)
        }
    }
}

#Preview {
    ContentView()
        .environment(ActivitySession(host: PreviewRuntimeHost()))
}
