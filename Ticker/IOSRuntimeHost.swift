//
//  IOSRuntimeHost.swift
//  Ticker
//
//  Created by Steve Roe on 7/11/24.
//

import UIKit

/// The iOS and iPadOS runtime host.
///
/// The `audio` background mode keeps the app running while cues play, so timing can start at
/// once. That only holds while sound is playing, and rests have 30-second silent gaps, so the
/// screen is kept from auto-locking for the length of an activity. A manual lock can still
/// suspend the app.
final class IOSRuntimeHost: RuntimeHost {
    let leadIn = 3

    func acquire(onReady: @escaping () -> Void, onLost: @escaping () -> Void) {
        // SwiftUI has no equivalent of the idle timer setting.
        UIApplication.shared.isIdleTimerDisabled = true
        onReady()
    }

    func relinquish() {
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
