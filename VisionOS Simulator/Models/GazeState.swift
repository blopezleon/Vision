//
//  GazeState.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import Foundation
import CoreGraphics

/// Represents the current state of gaze tracking
struct GazeState {
    /// Normalized gaze position (0.0 to 1.0)
    var position: CGPoint
    /// Whether gaze is currently being tracked
    var isTracking: Bool
    /// Confidence level of the gaze estimation (0.0 to 1.0)
    var confidence: Float
    
    static let initial = GazeState(
        position: CGPoint(x: 0.5, y: 0.5),
        isTracking: false,
        confidence: 0.0
    )
}

/// Represents the current state of hand tracking
struct HandState {
    /// Whether a pinch gesture is currently detected
    var isPinching: Bool
    /// Whether the hand is in a scroll gesture
    var isScrolling: Bool
    /// Current hand position in normalized coordinates
    var position: CGPoint
    /// Confidence level of the hand tracking
    var confidence: Float
    /// Duration of current pinch (for tap vs drag detection)
    var pinchDuration: TimeInterval
    
    static let initial = HandState(
        isPinching: false,
        isScrolling: false,
        position: CGPoint(x: 0.5, y: 0.5),
        confidence: 0.0,
        pinchDuration: 0.0
    )
}

/// Represents the overall system state
struct SystemState {
    var gaze: GazeState
    var hand: HandState
    var isCalibrated: Bool
    var isTracking: Bool
    
    static let initial = SystemState(
        gaze: .initial,
        hand: .initial,
        isCalibrated: false,
        isTracking: false
    )
}
