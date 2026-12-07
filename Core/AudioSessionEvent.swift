//
//  AudioSessionEvent.swift
//  Ticker
//

/// Something the system did to the audio session.
enum AudioSessionEvent {
    /// The session is no longer active: an interruption such as Siri or a call, a media-services
    /// reset, or a deactivation by the system.
    case sessionLost
    /// The audio output changed because a device, such as AirPods, connected or disconnected.
    /// The session may still be active.
    case outputChanged
}
