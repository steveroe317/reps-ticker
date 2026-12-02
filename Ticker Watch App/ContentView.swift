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
        CoreContentView(imageFontSize: imageFontSize)
    }
}

#Preview {
    ContentView()
        .environment(ActivitySession(host: PreviewRuntimeHost()))
}
