//
//  InputSynthesisService.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import CoreGraphics
import Foundation
import Combine
import AppKit
import ApplicationServices

/// Service responsible for synthesizing system input events from gaze and hand tracking
@MainActor
class InputSynthesisService: ObservableObject {
    @Published var isEnabled = false
    @Published var hasAccessibilityPermission = false
    
    private var cancellables = Set<AnyCancellable>()
    private var lastMousePosition: CGPoint?
    private var isMousePressed = false
    
    // Input synthesis settings
    private let cursorSmoothingFactor: Float = 0.8
    private let minimumMovementThreshold: Float = 2.0 // Minimum pixels to move cursor
    private let scrollSensitivity: Float = 2.0
    
    init() {
        checkAccessibilityPermission()
    }
    
    func startTracking(gazeService: GazeTrackingService, handService: HandTrackingService) {
        // Subscribe to gaze changes for cursor movement
        gazeService.$currentGaze
            .combineLatest(handService.$currentHand)
            .sink { [weak self] gazeState, handState in
                self?.processInput(gazeState: gazeState, handState: handState)
            }
            .store(in: &cancellables)
    }
    
    func stopTracking() {
        cancellables.removeAll()
        releaseMouseIfPressed()
    }
    
    private func processInput(gazeState: GazeState, handState: HandState) {
        guard isEnabled && hasAccessibilityPermission else { return }
        guard gazeState.isTracking && gazeState.confidence > 0.3 else { return }
        
        // Convert gaze position to screen coordinates
        let screenPosition = gazeToScreenPosition(gazeState.position)
        
        // Handle cursor movement
        moveCursor(to: screenPosition)
        
        // Handle gestures
        handleGestures(handState: handState, screenPosition: screenPosition)
    }
    
    private func gazeToScreenPosition(_ gazePosition: CGPoint) -> CGPoint {
        guard let screenSize = NSScreen.main?.frame.size else {
            return CGPoint(x: 0, y: 0)
        }
        
        // Map normalized gaze position (0-1) to screen coordinates
        let screenX = gazePosition.x * screenSize.width
        let screenY = (1.0 - gazePosition.y) * screenSize.height // Flip Y coordinate
        
        return CGPoint(x: screenX, y: screenY)
    }
    
    private func moveCursor(to position: CGPoint) {
        // Apply smoothing to cursor movement
        let smoothedPosition = applyCursorSmoothing(to: position)
        
        // Check if movement is significant enough
        if let lastPosition = lastMousePosition {
            let movement = distance(from: lastPosition, to: smoothedPosition)
            if movement < minimumMovementThreshold {
                return
            }
        }
        
        // Create and post mouse moved event
        let mouseEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: smoothedPosition,
            mouseButton: .left
        )
        
        mouseEvent?.post(tap: CGEventTapLocation.cghidEventTap)
        lastMousePosition = smoothedPosition
    }
    
    private func applyCursorSmoothing(to position: CGPoint) -> CGPoint {
        guard let lastPosition = lastMousePosition else {
            return position
        }
        
        let smoothedX = Float(lastPosition.x) * (1.0 - cursorSmoothingFactor) + Float(position.x) * cursorSmoothingFactor
        let smoothedY = Float(lastPosition.y) * (1.0 - cursorSmoothingFactor) + Float(position.y) * cursorSmoothingFactor
        
        return CGPoint(x: Double(smoothedX), y: Double(smoothedY))
    }
    
    private func handleGestures(handState: HandState, screenPosition: CGPoint) {
        // Handle tap gesture (short pinch)
        if handState.isPinching && handState.pinchDuration > 0 && handState.pinchDuration < 0.3 && !isMousePressed {
            performMouseClick(at: screenPosition)
        }
        
        // Handle drag gesture (long pinch)
        if handState.isPinching && handState.pinchDuration >= 0.3 {
            if !isMousePressed {
                performMouseDown(at: screenPosition)
            }
        } else {
            if isMousePressed {
                performMouseUp(at: screenPosition)
            }
        }
        
        // Handle scroll gesture
        if handState.isScrolling && !handState.isPinching {
            // Calculate scroll delta based on hand movement
            let scrollDelta = calculateScrollDelta(from: handState.position)
            if abs(scrollDelta) > 0.1 { // 0.1 is an example threshold
                performScrollGesture(verticalDelta: scrollDelta)
            }
        }
    }
    
    private func performMouseClick(at position: CGPoint) {
        // Mouse down
        let mouseDownEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: position,
            mouseButton: .left
        )
        mouseDownEvent?.post(tap: CGEventTapLocation.cghidEventTap)
        
        // Small delay
        usleep(50000) // 50ms
        
        // Mouse up
        let mouseUpEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: position,
            mouseButton: .left
        )
        mouseUpEvent?.post(tap: CGEventTapLocation.cghidEventTap)
    }
    
    private func performMouseDown(at position: CGPoint) {
        let mouseDownEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: position,
            mouseButton: .left
        )
        mouseDownEvent?.post(tap: CGEventTapLocation.cghidEventTap)
        isMousePressed = true
    }
    
    private func performMouseUp(at position: CGPoint) {
        let mouseUpEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: position,
            mouseButton: .left
        )
        mouseUpEvent?.post(tap: CGEventTapLocation.cghidEventTap)
        isMousePressed = false
    }
    
    private func performScrollGesture(verticalDelta: CGFloat) {
        // Use the vertical delta from hand movement to control scroll
        let scrollAmount = Int32(-verticalDelta * CGFloat(scrollSensitivity)) // Invert delta for natural scrolling
        
        let scrollEvent = CGEvent(
            scrollWheelEvent2Source: nil,
            units: .pixel,
            wheelCount: 1,
            wheel1: scrollAmount,
            wheel2: 0,
            wheel3: 0
        )
        
        scrollEvent?.post(tap: CGEventTapLocation.cghidEventTap)
    }
    
    private func releaseMouseIfPressed() {
        if isMousePressed {
            let mouseUpEvent = CGEvent(
                mouseEventSource: nil,
                mouseType: .leftMouseUp,
                mouseCursorPosition: lastMousePosition ?? CGPoint(x: 0, y: 0),
                mouseButton: .left
            )
            mouseUpEvent?.post(tap: CGEventTapLocation.cghidEventTap)
            isMousePressed = false
        }
    }
    
    private func checkAccessibilityPermission() {
        // Check if the app has accessibility permissions
        let trusted = AXIsProcessTrusted()
        hasAccessibilityPermission = trusted
        
        if !trusted {
            requestAccessibilityPermission()
        }
    }
    
    private func requestAccessibilityPermission() {
        // Request accessibility permission
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
    
    private func calculateScrollDelta(from handPosition: CGPoint) -> CGFloat {
        // Calculate scroll delta based on hand movement
        // This is a simplified implementation - in a real app you'd track hand movement history
        guard let lastPosition = lastMousePosition else {
            return 0.0
        }
        
        let deltaY = handPosition.y - lastPosition.y
        return deltaY
    }
    
    private func distance(from point1: CGPoint, to point2: CGPoint) -> Float {
        let dx = point1.x - point2.x
        let dy = point1.y - point2.y
        return Float(sqrt(dx * dx + dy * dy))
    }
}

// MARK: - Input Synthesis Errors
enum InputSynthesisError: LocalizedError {
    case accessibilityPermissionDenied
    case invalidScreenSize
    case eventCreationFailed
    
    var errorDescription: String? {
        switch self {
        case .accessibilityPermissionDenied:
            return "Accessibility permission is required for input synthesis"
        case .invalidScreenSize:
            return "Unable to determine screen size"
        case .eventCreationFailed:
            return "Failed to create input event"
        }
    }
}
