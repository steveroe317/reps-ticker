//
//  IOSRuntimeHost.swift
//  Ticker
//
//  Created by Steve Roe on 7/11/24.
//

import UIKit

/// The iOS and iPadOS runtime host.
///
/// Activities run while Ticker is on screen; the app has no background mode. The screen is kept
/// from auto-locking for the length of an activity, and leaving the app pauses a stretch or
/// stops reps (`ActivitySession.appDidEnterBackground()`). Timing can start at once.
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
