//
//  GazeTrackingService.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import Vision
import CoreGraphics
import Combine

/// Service responsible for gaze tracking using Vision Framework
@MainActor
class GazeTrackingService: ObservableObject {
    @Published var currentGaze: GazeState = .initial
    @Published var isCalibrated = false
    
    // Calibration data
    private var calibrationPoints: [CalibrationPoint] = []
    private var calibrationMatrix: CalibrationMatrix?
    
    // Smoothing
    private var gazeHistory: [CGPoint] = []
    private let maxHistoryCount = 10
    private let smoothingFactor: Float = 0.7
    
    // Eye tracking constants
    private let minConfidence: Float = 0.3
    private let eyeAspectRatioThreshold: Float = 0.25
    
    init() {
        // Initialize with default calibration if available
        loadCalibrationData()
    }
    
    func processFaceObservation(_ faceObservation: VNFaceObservation) {
        guard let landmarks = faceObservation.landmarks else {
            updateGazeState(isTracking: false, confidence: 0.0)
            return
        }
        
        // Extract eye landmarks
        guard let leftEye = landmarks.leftEye,
              let rightEye = landmarks.rightEye,
              let leftPupil = landmarks.leftPupil,
              let rightPupil = landmarks.rightPupil else {
            updateGazeState(isTracking: false, confidence: 0.0)
            return
        }
        
        // Calculate eye aspect ratios for confidence
        let leftEAR = calculateEyeAspectRatio(eyePoints: leftEye.normalizedPoints)
        let rightEAR = calculateEyeAspectRatio(eyePoints: rightEye.normalizedPoints)
        
        // Check if eyes are open (confidence indicator)
        let avgEAR = (leftEAR + rightEAR) / 2.0
        let confidence = avgEAR > eyeAspectRatioThreshold ? faceObservation.confidence : 0.0
        
        guard confidence > minConfidence else {
            updateGazeState(isTracking: false, confidence: confidence)
            return
        }
        
        // Calculate gaze direction
        let gazePoint = calculateGazePoint(
            leftPupil: leftPupil.normalizedPoints.first,
            rightPupil: rightPupil.normalizedPoints.first,
            faceBoundingBox: faceObservation.boundingBox
        )
        
        // Apply smoothing
        let smoothedGaze = applySmoothing(to: gazePoint)
        
        // Apply calibration if available
        let calibratedGaze = applyCalibration(to: smoothedGaze)
        
        updateGazeState(
            position: calibratedGaze,
            isTracking: true,
            confidence: confidence
        )
    }
    
    private func calculateEyeAspectRatio(eyePoints: [CGPoint]) -> Float {
        guard eyePoints.count >= 6 else { return 0.0 }
        
        // Calculate distances between specific eye points
        let vertical1 = distance(from: eyePoints[1], to: eyePoints[5])
        let vertical2 = distance(from: eyePoints[2], to: eyePoints[4])
        let horizontal = distance(from: eyePoints[0], to: eyePoints[3])
        
        guard horizontal > 0 else { return 0.0 }
        
        let verticalAvg = (vertical1 + vertical2) / 2.0
        return Float(verticalAvg / horizontal)
    }
    
    private func calculateGazePoint(leftPupil: CGPoint?, rightPupil: CGPoint?, faceBoundingBox: CGRect) -> CGPoint {
        guard let leftPupil = leftPupil,
              let rightPupil = rightPupil else {
            return CGPoint(x: 0.5, y: 0.5) // Center if no pupil data
        }
        
        // Calculate center of both pupils
        let pupilCenter = CGPoint(
            x: (leftPupil.x + rightPupil.x) / 2.0,
            y: (leftPupil.y + rightPupil.y) / 2.0
        )
        
        // Enhanced gaze calculation using face geometry
        // Calculate face center
        let faceCenter = CGPoint(
            x: faceBoundingBox.midX,
            y: faceBoundingBox.midY
        )
        
        // Calculate offset from face center (normalized)
        let offsetX = (pupilCenter.x - faceCenter.x) / faceBoundingBox.width
        let offsetY = (pupilCenter.y - faceCenter.y) / faceBoundingBox.height
        
        // Apply gaze sensitivity multiplier for more responsive tracking
        let gazeSensitivity: Double = 3.0
        let gazeX = 0.5 + (offsetX * gazeSensitivity)
        let gazeY = 0.5 + (offsetY * gazeSensitivity)
        
        // Clamp to valid range with some margin for natural eye movement
        let clampedX = max(0.1, min(0.9, gazeX))
        let clampedY = max(0.1, min(0.9, gazeY))
        
        return CGPoint(x: clampedX, y: clampedY)
    }
    
    private func applySmoothing(to point: CGPoint) -> CGPoint {
        gazeHistory.append(point)
        
        if gazeHistory.count > maxHistoryCount {
            gazeHistory.removeFirst()
        }
        
        // Calculate weighted average
        let weights = stride(from: 1.0, through: Double(gazeHistory.count), by: 1.0).map { Float($0) }
        let totalWeight = weights.reduce(0, +)
        
        var weightedX: Float = 0.0
        var weightedY: Float = 0.0
        
        for (index, point) in gazeHistory.enumerated() {
            let weight = weights[index] / totalWeight
            weightedX += Float(point.x) * weight
            weightedY += Float(point.y) * weight
        }
        
        // Apply smoothing factor
        let smoothedX = Float(currentGaze.position.x) * (1.0 - smoothingFactor) + weightedX * smoothingFactor
        let smoothedY = Float(currentGaze.position.y) * (1.0 - smoothingFactor) + weightedY * smoothingFactor
        
        return CGPoint(x: Double(smoothedX), y: Double(smoothedY))
    }
    
    private func applyCalibration(to point: CGPoint) -> CGPoint {
        guard let matrix = calibrationMatrix else {
            return point
        }
        
        // Apply calibration matrix transformation
        let calibratedX = matrix.a * Float(point.x) + matrix.b * Float(point.y) + matrix.c
        let calibratedY = matrix.d * Float(point.x) + matrix.e * Float(point.y) + matrix.f
        
        return CGPoint(
            x: Double(max(0.0, min(1.0, calibratedX))),
            y: Double(max(0.0, min(1.0, calibratedY)))
        )
    }
    
    private func updateGazeState(position: CGPoint? = nil, isTracking: Bool? = nil, confidence: Float? = nil) {
        DispatchQueue.main.async {
            var newState = self.currentGaze
            
            if let position = position {
                newState.position = position
            }
            if let isTracking = isTracking {
                newState.isTracking = isTracking
            }
            if let confidence = confidence {
                newState.confidence = confidence
            }
            
            self.currentGaze = newState
        }
    }
    
    // MARK: - Calibration
    
    func startCalibration() {
        calibrationPoints.removeAll()
        isCalibrated = false
    }
    
    func addCalibrationPoint(gazePoint: CGPoint, targetPoint: CGPoint) {
        let calibrationPoint = CalibrationPoint(gaze: gazePoint, target: targetPoint)
        calibrationPoints.append(calibrationPoint)
        
        // Minimum 4 points for calibration
        if calibrationPoints.count >= 4 {
            calculateCalibrationMatrix()
        }
    }
    
    private func calculateCalibrationMatrix() {
        guard calibrationPoints.count >= 4 else { 
            print("Need at least 4 calibration points, got \(calibrationPoints.count)")
            return 
        }
        
        print("Calculating calibration matrix with \(calibrationPoints.count) points:")
        
        // Enhanced calibration using least squares regression
        var sumX = 0.0, sumY = 0.0, sumGX = 0.0, sumGY = 0.0
        var sumXX = 0.0, sumYY = 0.0, sumGXGX = 0.0, sumGYGY = 0.0
        var sumXGX = 0.0, sumYGY = 0.0
        
        for point in calibrationPoints {
            let x = Double(point.target.x)
            let y = Double(point.target.y)
            let gx = Double(point.gaze.x)
            let gy = Double(point.gaze.y)
            
            print("  Target(\(String(format: "%.3f", x)), \(String(format: "%.3f", y))) -> Gaze(\(String(format: "%.3f", gx)), \(String(format: "%.3f", gy)))")
            
            sumX += x; sumY += y; sumGX += gx; sumGY += gy
            sumXX += x * x; sumYY += y * y
            sumGXGX += gx * gx; sumGYGY += gy * gy
            sumXGX += x * gx; sumYGY += y * gy
        }
        
        let n = Double(calibrationPoints.count)
        let denominatorX = n * sumXX - sumX * sumX
        let denominatorY = n * sumYY - sumY * sumY
        
        guard denominatorX != 0 && denominatorY != 0 else { 
            print("Calibration failed: singular matrix")
            return 
        }
        
        // Calculate calibration matrix coefficients
        let ax = (n * sumXGX - sumX * sumGX) / denominatorX
        let bx = (sumGX - ax * sumX) / n
        let ay = (n * sumYGY - sumY * sumGY) / denominatorY
        let by = (sumGY - ay * sumY) / n
        
        calibrationMatrix = CalibrationMatrix(
            a: Float(ax), b: 0.0, c: Float(bx),
            d: 0.0, e: Float(ay), f: Float(by)
        )
        
        print("Calibration matrix: a=\(ax), c=\(bx), e=\(ay), f=\(by)")
        
        isCalibrated = true
        saveCalibrationData()
    }
    
    private func loadCalibrationData() {
        // Load calibration from UserDefaults or file
        // This is a placeholder implementation
    }
    
    private func saveCalibrationData() {
        // Save calibration to UserDefaults or file
        // This is a placeholder implementation
    }
    
    private func distance(from point1: CGPoint, to point2: CGPoint) -> Double {
        let dx = point1.x - point2.x
        let dy = point1.y - point2.y
        return sqrt(dx * dx + dy * dy)
    }
}

// MARK: - Supporting Types
struct CalibrationPoint {
    let gaze: CGPoint
    let target: CGPoint
}

struct CalibrationMatrix {
    let a: Float, b: Float, c: Float
    let d: Float, e: Float, f: Float
}
