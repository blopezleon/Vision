//
//  CalibrationView.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import SwiftUI

struct CalibrationPointData {
    let target: CGPoint
    let gaze: CGPoint
    let timestamp: Date
}

struct CalibrationView: View {
    @ObservedObject var coordinator: VisionCoordinator
    @State private var currentCalibrationPoint = 0
    @State private var isCalibrating = false
    @State private var isWaitingForPinch = false
    @State private var calibrationData: [CalibrationPointData] = []
    @Environment(\.dismiss) private var dismiss
    
    private let calibrationPoints = [
        CGPoint(x: 0.2, y: 0.2),   // Top-left
        CGPoint(x: 0.8, y: 0.2),   // Top-right
        CGPoint(x: 0.2, y: 0.8),   // Bottom-left
        CGPoint(x: 0.8, y: 0.8),   // Bottom-right
        CGPoint(x: 0.5, y: 0.5),   // Center
    ]
    
    var body: some View {
        ZStack {
            // Full screen background
            Color.black
                .ignoresSafeArea()
            
            if !isCalibrating {
                // Start screen
                VStack(spacing: 40) {
                    VStack(spacing: 16) {
                        Image(systemName: "eye.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.white)
                        
                        Text("Gaze Calibration")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Look at each dot and pinch to confirm when you're looking at it")
                            .font(.title3)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    
                    VStack(spacing: 20) {
                        Button("Start Calibration") {
                            startCalibration()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .font(.title2)
                        
                        Button("Exit Calibration") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }
                }
            } else {
                // Full screen calibration
                GeometryReader { geometry in
                    VStack(spacing: 20) {
                        // Header with progress
                        VStack(spacing: 12) {
                            HStack {
                                Button("Exit") {
                                    cancelCalibration()
                                }
                                .buttonStyle(.bordered)
                                .foregroundColor(.white)
                                
                                Spacer()
                                
                                Text("Point \(currentCalibrationPoint + 1) of \(calibrationPoints.count)")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                Button("Skip") {
                                    skipCalibrationPoint()
                                }
                                .buttonStyle(.bordered)
                                .foregroundColor(.white)
                                .disabled(currentCalibrationPoint >= calibrationPoints.count - 1)
                            }
                            .padding(.horizontal, 20)
                            
                            // Progress bar
                            ProgressView(value: Double(currentCalibrationPoint), total: Double(calibrationPoints.count - 1))
                                .progressViewStyle(LinearProgressViewStyle(tint: .green))
                                .frame(height: 8)
                                .padding(.horizontal, 40)
                        }
                        .padding(.top, 20)
                        
                        Spacer()
                        
                        // Instructions
                        VStack(spacing: 8) {
                            Text("Look at the dot")
                                .font(.title2)
                                .foregroundColor(.white)
                            
                            if isWaitingForPinch {
                                Text("Pinch to confirm")
                                    .font(.title3)
                                    .foregroundColor(.green)
                                    .fontWeight(.semibold)
                            } else {
                                Text("Position your eyes on the dot")
                                    .font(.title3)
                                    .foregroundColor(.blue)
                            }
                        }
                        
                        Spacer()
                        
                        // Calibration target with gaze feedback
                        ZStack {
                            // Show current gaze position for reference
                            if coordinator.systemState.gaze.isTracking {
                                Circle()
                                    .fill(.blue.opacity(0.3))
                                    .frame(width: 30, height: 30)
                                    .position(
                                        x: coordinator.systemState.gaze.position.x * geometry.size.width,
                                        y: coordinator.systemState.gaze.position.y * geometry.size.height
                                    )
                            }
                            
                            CalibrationTarget(
                                position: calibrationPoints[currentCalibrationPoint],
                                isActive: true,
                                isWaitingForPinch: isWaitingForPinch,
                                screenSize: geometry.size
                            )
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        
                        Spacer()
                    }
                }
                .onChange(of: coordinator.systemState.hand.isPinching) { isPinching in
                    if isCalibrating && isWaitingForPinch && isPinching {
                        // User pinched to confirm - collect calibration data
                        confirmCalibrationPoint()
                    }
                }
            }
            
            // Calibration complete overlay
            if coordinator.systemState.isCalibrated && !isCalibrating {
                VStack(spacing: 40) {
                    VStack(spacing: 20) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 100))
                            .foregroundColor(.green)
                        
                        Text("Calibration Complete!")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Your gaze tracking is now calibrated and ready to use.")
                            .font(.title3)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    
                    Button("Continue") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .font(.title2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.9))
                .ignoresSafeArea()
            }
        }
    }
    
    private func startCalibration() {
        coordinator.startCalibration()
        currentCalibrationPoint = 0
        isCalibrating = true
        isWaitingForPinch = false
        calibrationData.removeAll()
        startCurrentPoint()
    }
    
    private func startCurrentPoint() {
        isWaitingForPinch = false
        
        // Wait a moment for user to position their eyes
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            isWaitingForPinch = true
        }
    }
    
    private func confirmCalibrationPoint() {
        let targetPoint = calibrationPoints[currentCalibrationPoint]
        let gazePoint = coordinator.systemState.gaze.position
        
        // Store calibration data
        let calibrationDataPoint = CalibrationPointData(
            target: targetPoint,
            gaze: gazePoint,
            timestamp: Date()
        )
        calibrationData.append(calibrationDataPoint)
        
        // Add to coordinator
        coordinator.addCalibrationPoint(targetPoint: targetPoint)
        
        // Move to next point
        if currentCalibrationPoint < calibrationPoints.count - 1 {
            currentCalibrationPoint += 1
            startCurrentPoint()
        } else {
            completeCalibration()
        }
    }
    
    private func skipCalibrationPoint() {
        if currentCalibrationPoint < calibrationPoints.count - 1 {
            currentCalibrationPoint += 1
            startCurrentPoint()
        } else {
            completeCalibration()
        }
    }
    
    private func cancelCalibration() {
        isCalibrating = false
        currentCalibrationPoint = 0
        isWaitingForPinch = false
        calibrationData.removeAll()
    }
    
    private func completeCalibration() {
        isCalibrating = false
        currentCalibrationPoint = 0
        isWaitingForPinch = false
        
        // Print calibration data for debugging
        print("Calibration completed with \(calibrationData.count) points:")
        for (index, data) in calibrationData.enumerated() {
            print("Point \(index + 1): Target(\(data.target.x), \(data.target.y)) -> Gaze(\(data.gaze.x), \(data.gaze.y))")
        }
    }
}

struct CalibrationTarget: View {
    let position: CGPoint
    let isActive: Bool
    let isWaitingForPinch: Bool
    let screenSize: CGSize
    
    private var targetSize: CGFloat {
        // Scale target size based on screen size
        return min(screenSize.width, screenSize.height) * 0.08
    }
    
    private var pulseSize: CGFloat {
        return targetSize * 2.5
    }
    
    var body: some View {
        ZStack {
            // Pulsing animation when waiting for pinch
            if isWaitingForPinch {
                Circle()
                    .stroke(.green, lineWidth: 3)
                    .frame(width: pulseSize, height: pulseSize)
                    .position(
                        x: position.x * screenSize.width,
                        y: position.y * screenSize.height
                    )
                    .opacity(0.3)
                    .scaleEffect(1.2)
                    .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: isWaitingForPinch)
            }
            
            // Outer ring
            Circle()
                .stroke(isActive ? (isWaitingForPinch ? .green : .blue) : .gray, lineWidth: 4)
                .frame(width: targetSize * 2, height: targetSize * 2)
                .position(
                    x: position.x * screenSize.width,
                    y: position.y * screenSize.height
                )
            
            // Inner circle
            Circle()
                .fill(isActive ? (isWaitingForPinch ? .green : .blue) : .gray)
                .frame(width: targetSize, height: targetSize)
                .position(
                    x: position.x * screenSize.width,
                    y: position.y * screenSize.height
                )
            
            // Center dot
            Circle()
                .fill(.white)
                .frame(width: targetSize * 0.3, height: targetSize * 0.3)
                .position(
                    x: position.x * screenSize.width,
                    y: position.y * screenSize.height
                )
        }
        .animation(.easeInOut(duration: 0.3), value: isActive)
    }
}

#Preview {
    CalibrationView(coordinator: VisionCoordinator())
}
