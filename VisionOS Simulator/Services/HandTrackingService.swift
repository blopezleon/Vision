//
//  HandTrackingService.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import Vision
import CoreGraphics
import Combine

/// Service responsible for hand gesture tracking using Vision Framework
@MainActor
class HandTrackingService: ObservableObject {
    @Published var currentHand: HandState = .initial
    
    // Gesture detection thresholds
    private let pinchThreshold: Float = 0.03 // Distance threshold for pinch detection
    private let tapDuration: TimeInterval = 0.3 // Maximum duration for tap gesture
    private let scrollThreshold: Float = 0.02 // Minimum movement for scroll detection
    
    // State tracking
    private var lastPinchState = false
    private var pinchStartTime: Date?
    private var lastHandPosition: CGPoint?
    private var scrollStartPosition: CGPoint?
    
    // Smoothing
    private var handPositionHistory: [CGPoint] = []
    private let maxHistoryCount = 5
    private let smoothingFactor: Float = 0.6
    
    // Confidence thresholds
    private let minConfidence: Float = 0.5
    
    init() {
        // Initialize hand tracking service
    }
    
    func processHandObservation(_ handObservation: VNHumanHandPoseObservation) {
        guard handObservation.confidence > minConfidence else {
            updateHandState(isTracking: false, confidence: handObservation.confidence)
            return
        }
        
        // Extract hand landmarks
        guard let indexTip = try? handObservation.recognizedPoint(.indexTip),
              let thumbTip = try? handObservation.recognizedPoint(.thumbTip),
              let wrist = try? handObservation.recognizedPoint(.wrist) else {
            updateHandState(isTracking: false, confidence: 0.0)
            return
        }
        
        // Check confidence of individual points
        guard indexTip.confidence > minConfidence,
              thumbTip.confidence > minConfidence,
              wrist.confidence > minConfidence else {
            updateHandState(isTracking: false, confidence: handObservation.confidence)
            return
        }
        
        // Calculate hand center position
        let handPosition = calculateHandPosition(indexTip: indexTip, thumbTip: thumbTip, wrist: wrist)
        let smoothedPosition = applySmoothing(to: handPosition)
        
        // Detect pinch gesture
        let pinchDistance = distance(from: indexTip.location, to: thumbTip.location)
        let isPinching = pinchDistance < pinchThreshold
        
        // Detect scroll gesture
        let isScrolling = detectScrollGesture(currentPosition: smoothedPosition)
        
        // Update pinch duration
        let pinchDuration = updatePinchDuration(isPinching: isPinching)
        
        updateHandState(
            position: smoothedPosition,
            isPinching: isPinching,
            isScrolling: isScrolling,
            pinchDuration: pinchDuration,
            confidence: handObservation.confidence
        )
        
        // Update tracking variables
        lastPinchState = isPinching
        lastHandPosition = smoothedPosition
    }
    
    private func calculateHandPosition(indexTip: VNRecognizedPoint, thumbTip: VNRecognizedPoint, wrist: VNRecognizedPoint) -> CGPoint {
        // Calculate center point of the hand triangle
        let centerX = (indexTip.location.x + thumbTip.location.x + wrist.location.x) / 3.0
        let centerY = (indexTip.location.y + thumbTip.location.y + wrist.location.y) / 3.0
        
        return CGPoint(x: centerX, y: centerY)
    }
    
    private func applySmoothing(to point: CGPoint) -> CGPoint {
        handPositionHistory.append(point)
        
        if handPositionHistory.count > maxHistoryCount {
            handPositionHistory.removeFirst()
        }
        
        // Calculate weighted average
        let weights = stride(from: 1.0, through: Double(handPositionHistory.count), by: 1.0).map { Float($0) }
        let totalWeight = weights.reduce(0, +)
        
        var weightedX: Float = 0.0
        var weightedY: Float = 0.0
        
        for (index, point) in handPositionHistory.enumerated() {
            let weight = weights[index] / totalWeight
            weightedX += Float(point.x) * weight
            weightedY += Float(point.y) * weight
        }
        
        // Apply smoothing factor
        let smoothedX = Float(currentHand.position.x) * (1.0 - smoothingFactor) + weightedX * smoothingFactor
        let smoothedY = Float(currentHand.position.y) * (1.0 - smoothingFactor) + weightedY * smoothingFactor
        
        return CGPoint(x: Double(smoothedX), y: Double(smoothedY))
    }
    
    private func detectScrollGesture(currentPosition: CGPoint) -> Bool {
        guard let lastPosition = lastHandPosition else {
            scrollStartPosition = currentPosition
            return false
        }
        
        // Calculate movement distance
        let movement = distance(from: lastPosition, to: currentPosition)
        
        // Check if movement is significant enough for scrolling
        if movement > scrollThreshold {
            if scrollStartPosition == nil {
                scrollStartPosition = lastPosition
            }
            return true
        }
        
        // Reset scroll state if movement is too small
        if movement < scrollThreshold / 2 {
            scrollStartPosition = nil
        }
        
        return false
    }
    
    private func updatePinchDuration(isPinching: Bool) -> TimeInterval {
        let now = Date()
        
        if isPinching && !lastPinchState {
            // Pinch started
            pinchStartTime = now
            return 0.0
        } else if isPinching && lastPinchState {
            // Pinch continuing
            if let startTime = pinchStartTime {
                return now.timeIntervalSince(startTime)
            }
            return 0.0
        } else {
            // Pinch ended
            pinchStartTime = nil
            return 0.0
        }
    }
    
    private func updateHandState(
        position: CGPoint? = nil,
        isPinching: Bool? = nil,
        isScrolling: Bool? = nil,
        pinchDuration: TimeInterval? = nil,
        confidence: Float? = nil
    ) {
        DispatchQueue.main.async {
            var newState = self.currentHand
            
            if let position = position {
                newState.position = position
            }
            if let isPinching = isPinching {
                newState.isPinching = isPinching
            }
            if let isScrolling = isScrolling {
                newState.isScrolling = isScrolling
            }
            if let pinchDuration = pinchDuration {
                newState.pinchDuration = pinchDuration
            }
            if let confidence = confidence {
                newState.confidence = confidence
            }
            
            self.currentHand = newState
        }
    }
    
    private func updateHandState(isTracking: Bool, confidence: Float) {
        DispatchQueue.main.async {
            var newState = self.currentHand
            newState.isPinching = false
            newState.isScrolling = false
            newState.pinchDuration = 0.0
            newState.confidence = confidence
            self.currentHand = newState
        }
    }
    
    private func distance(from point1: CGPoint, to point2: CGPoint) -> Float {
        let dx = point1.x - point2.x
        let dy = point1.y - point2.y
        return Float(sqrt(dx * dx + dy * dy))
    }
    
    // MARK: - Gesture Recognition Helpers
    
    /// Determines if the current gesture is a tap (short pinch)
    var isTapGesture: Bool {
        return currentHand.isPinching && currentHand.pinchDuration > 0 && currentHand.pinchDuration < tapDuration
    }
    
    /// Determines if the current gesture is a drag (long pinch with movement)
    var isDragGesture: Bool {
        return currentHand.isPinching && currentHand.pinchDuration >= tapDuration
    }
    
    /// Determines if the current gesture is a scroll
    var isScrollGesture: Bool {
        return currentHand.isScrolling && !currentHand.isPinching
    }
}
