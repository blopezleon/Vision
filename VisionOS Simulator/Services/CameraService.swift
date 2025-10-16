//
//  CameraService.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import AVFoundation
import Vision
import CoreVideo
import Combine

/// Service responsible for camera capture and video frame processing
@MainActor
class CameraService: NSObject, ObservableObject {
    @Published var isAuthorized = false
    @Published var isRunning = false
    @Published var error: Error?
    @Published var currentFaceObservation: VNFaceObservation?
    @Published var currentHandObservation: VNHumanHandPoseObservation?
    
    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureVideoDataOutput?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    // Vision requests
    private let faceLandmarksRequest = VNDetectFaceLandmarksRequest()
    private let handPoseRequest = VNDetectHumanHandPoseRequest()
    
    // Frame processing
    private let frameProcessingQueue = DispatchQueue(label: "frame.processing", qos: .userInitiated)
    private var frameCount = 0
    private let processingInterval = 2 // Process every 2nd frame for performance
    
    override init() {
        super.init()
        setupVisionRequests()
    }
    
    func requestCameraPermission() async {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        print("Camera permission status: \(status.rawValue)")
        
        switch status {
        case .authorized:
            isAuthorized = true
            print("Camera permission already granted")
        case .notDetermined:
            print("Requesting camera permission...")
            isAuthorized = await AVCaptureDevice.requestAccess(for: .video)
            print("Camera permission result: \(isAuthorized)")
        case .denied, .restricted:
            isAuthorized = false
            error = CameraError.permissionDenied
            print("Camera permission denied or restricted")
        @unknown default:
            isAuthorized = false
            error = CameraError.unknownError
            print("Unknown camera permission status")
        }
    }
    
    func startCapture() async {
        print("Starting camera capture, authorized: \(isAuthorized)")
        guard isAuthorized else {
            error = CameraError.notAuthorized
            print("Camera not authorized, cannot start capture")
            return
        }
        
        await MainActor.run {
            setupCaptureSession()
            startSession()
        }
    }
    
    func stopCapture() {
        captureSession?.stopRunning()
        isRunning = false
    }
    
    private func setupCaptureSession() {
        print("Setting up capture session...")
        captureSession = AVCaptureSession()
        guard let captureSession = captureSession else { 
            print("Failed to create capture session")
            return 
        }
        
        captureSession.sessionPreset = .high
        print("Capture session preset set to high")
        
        // Setup camera input
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let cameraInput = try? AVCaptureDeviceInput(device: camera) else {
            error = CameraError.cameraUnavailable
            print("Failed to get camera or create camera input")
            return
        }
        
        print("Camera input created successfully")
        
        if captureSession.canAddInput(cameraInput) {
            captureSession.addInput(cameraInput)
        }
        
        // Setup video output
        videoOutput = AVCaptureVideoDataOutput()
        guard let videoOutput = videoOutput else { return }
        
        videoOutput.setSampleBufferDelegate(self, queue: frameProcessingQueue)
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        
        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
        }
        
        // Setup preview layer
        previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
        previewLayer?.videoGravity = .resizeAspectFill
    }
    
    private func startSession() {
        guard let captureSession = captureSession else { 
            print("No capture session to start")
            return 
        }
        
        print("Starting capture session...")
        DispatchQueue.global(qos: .userInitiated).async {
            captureSession.startRunning()
            DispatchQueue.main.async {
                self.isRunning = captureSession.isRunning
                print("Capture session running: \(captureSession.isRunning)")
            }
        }
    }
    
    private func setupVisionRequests() {
        faceLandmarksRequest.revision = VNDetectFaceLandmarksRequestRevision3
        handPoseRequest.maximumHandCount = 2
    }
    
    var previewLayerView: AVCaptureVideoPreviewLayer? {
        return previewLayer
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate
extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frameCount += 1
        
        // Skip frames for performance
        guard frameCount % processingInterval == 0 else { return }
        
        if frameCount % 60 == 0 { // Print every 60 frames (about once per second)
            print("Processing frame \(frameCount)")
        }
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { 
            print("Failed to get pixel buffer from sample buffer")
            return 
        }
        
        let imageRequestHandler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        
        do {
            // Process face landmarks and hand pose requests
            try imageRequestHandler.perform([faceLandmarksRequest, handPoseRequest])
            
            // Process results
            processVisionResults(faceResults: faceLandmarksRequest.results, handResults: handPoseRequest.results)
            
        } catch {
            DispatchQueue.main.async {
                self.error = error
            }
        }
    }
    
    private func processVisionResults(faceResults: [VNFaceObservation]?, handResults: [VNHumanHandPoseObservation]?) {
        DispatchQueue.main.async {
            // Process face results for gaze tracking
            if let faceResults = faceResults, let firstFace = faceResults.first {
                if self.frameCount % 120 == 0 { // Print every 120 frames (about every 2 seconds)
                    print("Face detected with confidence: \(firstFace.confidence)")
                }
                
                // Update UI with face observation
                self.currentFaceObservation = firstFace
                
                // Notify gaze tracking service
                NotificationCenter.default.post(
                    name: .faceObservationReceived,
                    object: firstFace
                )
            } else {
                if self.frameCount % 120 == 0 {
                    print("No face detected")
                }
                self.currentFaceObservation = nil
            }
            
            // Process hand results for gesture tracking
            if let handResults = handResults, let firstHand = handResults.first {
                if self.frameCount % 120 == 0 { // Print every 120 frames (about every 2 seconds)
                    print("Hand detected with confidence: \(firstHand.confidence)")
                }
                
                // Update UI with hand observation
                self.currentHandObservation = firstHand
                
                // Notify hand tracking service
                NotificationCenter.default.post(
                    name: .handObservationReceived,
                    object: firstHand
                )
            } else {
                if self.frameCount % 120 == 0 {
                    print("No hand detected")
                }
                self.currentHandObservation = nil
            }
        }
    }
}

// MARK: - Camera Errors
enum CameraError: LocalizedError {
    case permissionDenied
    case cameraUnavailable
    case notAuthorized
    case unknownError
    
    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Camera permission denied"
        case .cameraUnavailable:
            return "Camera is not available"
        case .notAuthorized:
            return "Camera access not authorized"
        case .unknownError:
            return "Unknown camera error"
        }
    }
}
