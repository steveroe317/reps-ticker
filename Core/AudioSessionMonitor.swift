//
//  AudioSessionMonitor.swift
//  Ticker
//

import AVFoundation
import os

/// Watches the shared audio session, logs what the system does to it, and reports the changes
/// that affect cues.
final class AudioSessionMonitor {
    private var observers: [Task<Void, Never>] = []

    /// - Parameter onEvent: called for each change that affects cues.
    init(onEvent: @escaping (AudioSessionEvent) -> Void) {
        observe(AVAudioSession.interruptionNotification) { note in
            let value = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard value == AVAudioSession.InterruptionType.began.rawValue else { return }
            let reason = note.userInfo?[AVAudioSessionInterruptionReasonKey] as? UInt ?? 0
            Logger.audio.notice("Audio session interrupted, reason \(reason)")
            onEvent(.sessionLost)
        }
        observe(AVAudioSession.mediaServicesWereResetNotification) { _ in
            Logger.audio.notice("Media services were reset")
            onEvent(.sessionLost)
        }
        observe(AVAudioSession.routeChangeNotification) { note in
            let value = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? 0
            let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
                .map(\.portType.rawValue)
                .joined(separator: ", ")
            Logger.audio.notice(
                "Audio route changed, reason \(value), outputs: \(outputs, privacy: .public)"
            )
            switch AVAudioSession.RouteChangeReason(rawValue: value) {
            case .newDeviceAvailable, .oldDeviceUnavailable:
                onEvent(.outputChanged)
            default:
                break
            }
        }
        if #available(iOS 27.0, watchOS 27.0, *) {
            // Replaces the interruption notification, which 27 deprecates.
            observe(AVAudioSession.didBecomeInactiveNotification) { note in
                let context = note.userInfo?[AVAudioSession.deactivationContextKey]
                    as? AVAudioSession.DeactivationContext
                guard context?.source == .system else { return }  // The gate did the others.
                let reason = context?.interruptionContext.map { Int($0.reason.rawValue) } ?? -1
                Logger.audio.notice("System deactivated the audio session, reason \(reason)")
                onEvent(.sessionLost)
            }
        }
    }

    deinit {
        for observer in observers {
            observer.cancel()
        }
    }

    private func observe(_ name: Notification.Name, handler: @escaping (Notification) -> Void) {
        observers.append(Task {
            for await note in NotificationCenter.default.notifications(named: name) {
                handler(note)
            }
        })
    }
}
