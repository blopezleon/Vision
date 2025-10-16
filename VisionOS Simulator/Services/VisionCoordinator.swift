//
//  VisionCoordinator.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import Foundation
import Combine
import Vision

/// Main coordinator that manages all vision services and their interactions
@MainActor
class VisionCoordinator: ObservableObject {
    @Published var systemState: SystemState = .initial
    @Published var isInitialized = false
    
    // Services
    let cameraService = CameraService()
    let gazeTrackingService = GazeTrackingService()
    let handTrackingService = HandTrackingService()
    let inputSynthesisService = InputSynthesisService()
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        setupNotifications()
        setupBindings()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    func initialize() async {
        print("VisionCoordinator: Initializing...")
        
        // Request camera permission
        await cameraService.requestCameraPermission()
        
        guard cameraService.isAuthorized else {
            print("VisionCoordinator: Camera not authorized")
            systemState.isTracking = false
            isInitialized = true
            return
        }
        
        print("VisionCoordinator: Camera authorized, starting capture...")
        
        // Start camera capture
        await cameraService.startCapture()
        
        // Start input synthesis
        inputSynthesisService.startTracking(
            gazeService: gazeTrackingService,
            handService: handTrackingService
        )
        
        systemState.isTracking = true
        isInitialized = true
        print("VisionCoordinator: Initialization complete, tracking: \(systemState.isTracking)")
    }
    
    func shutdown() {
        inputSynthesisService.stopTracking()
        cameraService.stopCapture()
        systemState.isTracking = false
    }
    
    func toggleInputSynthesis() {
        inputSynthesisService.isEnabled.toggle()
    }
    
    func startCalibration() {
        gazeTrackingService.startCalibration()
        systemState.isCalibrated = false
    }
    
    func addCalibrationPoint(targetPoint: CGPoint) {
        let gazePoint = gazeTrackingService.currentGaze.position
        gazeTrackingService.addCalibrationPoint(gazePoint: gazePoint, targetPoint: targetPoint)
    }
    
    private func setupNotifications() {
        // Listen for face observations
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleFaceObservation(_:)),
            name: .faceObservationReceived,
            object: nil
        )
        
        // Listen for hand observations
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleHandObservation(_:)),
            name: .handObservationReceived,
            object: nil
        )
    }
    
    private func setupBindings() {
        // Update system state when individual services change
        gazeTrackingService.$currentGaze
            .sink { [weak self] gazeState in
                self?.systemState.gaze = gazeState
            }
            .store(in: &cancellables)
        
        handTrackingService.$currentHand
            .sink { [weak self] handState in
                self?.systemState.hand = handState
            }
            .store(in: &cancellables)
        
        gazeTrackingService.$isCalibrated
            .sink { [weak self] isCalibrated in
                self?.systemState.isCalibrated = isCalibrated
            }
            .store(in: &cancellables)
        
        cameraService.$isRunning
            .sink { [weak self] isRunning in
                self?.systemState.isTracking = isRunning
            }
            .store(in: &cancellables)
    }
    
    @objc private func handleFaceObservation(_ notification: Notification) {
        guard let faceObservation = notification.object as? VNFaceObservation else { return }
        gazeTrackingService.processFaceObservation(faceObservation)
    }
    
    @objc private func handleHandObservation(_ notification: Notification) {
        guard let handObservation = notification.object as? VNHumanHandPoseObservation else { return }
        handTrackingService.processHandObservation(handObservation)
    }
}
