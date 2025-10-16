//
//  TrackingOverlayView.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import SwiftUI
import Vision
import AVFoundation

struct TrackingOverlayView: View {
    let faceObservation: VNFaceObservation?
    let handObservation: VNHumanHandPoseObservation?
    let viewSize: CGSize
    let previewLayer: AVCaptureVideoPreviewLayer?
    
    var body: some View {
        ZStack {
            // Live camera feed as background
            if let previewLayer = previewLayer {
                CameraBackgroundView(previewLayer: previewLayer)
                    .frame(width: viewSize.width, height: viewSize.height)
                    .clipped()
            } else {
                // Fallback black background if no camera
                Color.black
                    .frame(width: viewSize.width, height: viewSize.height)
            }
            
            // Tracking overlays on top of camera feed
            if let face = faceObservation {
                FaceOverlayView(face: face, viewSize: viewSize)
            }
            
            if let hand = handObservation {
                HandOverlayView(hand: hand, viewSize: viewSize)
            }
        }
    }
}

struct FaceOverlayView: View {
    let face: VNFaceObservation
    let viewSize: CGSize
    
    var body: some View {
        // Face bounding box with confidence indicator
        Rectangle()
            .stroke(.blue.opacity(0.8), lineWidth: 3)
            .frame(
                width: face.boundingBox.width * viewSize.width,
                height: face.boundingBox.height * viewSize.height
            )
            .position(
                x: face.boundingBox.midX * viewSize.width,
                y: (1.0 - face.boundingBox.midY) * viewSize.height
            )
            .overlay(
                // Confidence indicator
                Text("\(Int(face.confidence * 100))%")
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(4)
                    .background(.blue.opacity(0.8))
                    .cornerRadius(4)
                    .position(
                        x: face.boundingBox.midX * viewSize.width,
                        y: (1.0 - face.boundingBox.minY) * viewSize.height - 10
                    )
            )
        
        // Face center point
        Circle()
            .fill(.blue.opacity(0.8))
            .frame(width: 8, height: 8)
            .position(
                x: face.boundingBox.midX * viewSize.width,
                y: (1.0 - face.boundingBox.midY) * viewSize.height
            )
        
        // Eye landmarks with enhanced visualization
        if let landmarks = face.landmarks {
            EyeLandmarkView(landmarks: landmarks, face: face, viewSize: viewSize)
            
            // Additional face landmarks
            AdditionalFaceLandmarksView(landmarks: landmarks, face: face, viewSize: viewSize)
        }
    }
}

struct EyeLandmarkView: View {
    let landmarks: VNFaceLandmarks2D
    let face: VNFaceObservation
    let viewSize: CGSize
    
    var body: some View {
        Group {
            // Left eye with detailed landmarks
            if let leftEye = landmarks.leftEye {
                DetailedEyeView(eyePoints: leftEye.normalizedPoints, face: face, viewSize: viewSize, color: .green, eyeType: "Left")
            }
            
            // Right eye with detailed landmarks
            if let rightEye = landmarks.rightEye {
                DetailedEyeView(eyePoints: rightEye.normalizedPoints, face: face, viewSize: viewSize, color: .green, eyeType: "Right")
            }
            
            // Left pupil with center calculation
            if let leftPupil = landmarks.leftPupil {
                EnhancedPupilView(pupilPoints: leftPupil.normalizedPoints, face: face, viewSize: viewSize, color: .red, eyeType: "Left")
            }
            
            // Right pupil with center calculation
            if let rightPupil = landmarks.rightPupil {
                EnhancedPupilView(pupilPoints: rightPupil.normalizedPoints, face: face, viewSize: viewSize, color: .red, eyeType: "Right")
            }
            
            // Eye centers for gaze calculation
            if let leftPupil = landmarks.leftPupil, let rightPupil = landmarks.rightPupil {
                EyeCenterView(leftPupil: leftPupil.normalizedPoints, rightPupil: rightPupil.normalizedPoints, face: face, viewSize: viewSize)
            }
        }
    }
}

struct EyeView: View {
    let eyePoints: [CGPoint]
    let face: VNFaceObservation
    let viewSize: CGSize
    let color: Color
    
    var body: some View {
        Path { path in
            guard !eyePoints.isEmpty else { return }
            
            path.move(to: CGPoint(
                x: eyePoints[0].x * viewSize.width,
                y: (1.0 - eyePoints[0].y) * viewSize.height
            ))
            
            for point in eyePoints.dropFirst() {
                path.addLine(to: CGPoint(
                    x: point.x * viewSize.width,
                    y: (1.0 - point.y) * viewSize.height
                ))
            }
            
            path.closeSubpath()
        }
        .stroke(color, lineWidth: 1)
    }
}

struct DetailedEyeView: View {
    let eyePoints: [CGPoint]
    let face: VNFaceObservation
    let viewSize: CGSize
    let color: Color
    let eyeType: String
    
    var body: some View {
        Group {
            // Eye outline
            Path { path in
                guard !eyePoints.isEmpty else { return }
                
                path.move(to: CGPoint(
                    x: eyePoints[0].x * viewSize.width,
                    y: (1.0 - eyePoints[0].y) * viewSize.height
                ))
                
                for point in eyePoints.dropFirst() {
                    path.addLine(to: CGPoint(
                        x: point.x * viewSize.width,
                        y: (1.0 - point.y) * viewSize.height
                    ))
                }
                
                path.closeSubpath()
            }
            .stroke(color.opacity(0.8), lineWidth: 2)
            
            // Individual eye landmark points
            ForEach(Array(eyePoints.enumerated()), id: \.offset) { index, point in
                Circle()
                    .fill(.white.opacity(0.9))
                    .frame(width: 4, height: 4)
                    .overlay(
                        Circle()
                            .stroke(color.opacity(0.8), lineWidth: 1)
                            .frame(width: 4, height: 4)
                    )
                    .position(
                        x: point.x * viewSize.width,
                        y: (1.0 - point.y) * viewSize.height
                    )
            }
            
            // Eye center point
            if let eyeCenter = calculateEyeCenter(eyePoints) {
                Circle()
                    .fill(.yellow.opacity(0.8))
                    .frame(width: 8, height: 8)
                    .overlay(
                        Circle()
                            .stroke(.black.opacity(0.8), lineWidth: 1)
                            .frame(width: 8, height: 8)
                    )
                    .position(
                        x: eyeCenter.x * viewSize.width,
                        y: (1.0 - eyeCenter.y) * viewSize.height
                    )
            }
        }
    }
    
    private func calculateEyeCenter(_ points: [CGPoint]) -> CGPoint? {
        guard !points.isEmpty else { return nil }
        
        let avgX = points.map(\.x).reduce(0, +) / Double(points.count)
        let avgY = points.map(\.y).reduce(0, +) / Double(points.count)
        
        return CGPoint(x: avgX, y: avgY)
    }
}

struct EnhancedPupilView: View {
    let pupilPoints: [CGPoint]
    let face: VNFaceObservation
    let viewSize: CGSize
    let color: Color
    let eyeType: String
    
    var body: some View {
        Group {
            // Individual pupil points
            ForEach(Array(pupilPoints.enumerated()), id: \.offset) { index, point in
                Circle()
                    .fill(color.opacity(0.8))
                    .frame(width: 5, height: 5)
                    .overlay(
                        Circle()
                            .stroke(.white.opacity(0.9), lineWidth: 1)
                            .frame(width: 5, height: 5)
                    )
                    .position(
                        x: point.x * viewSize.width,
                        y: (1.0 - point.y) * viewSize.height
                    )
            }
            
            // Pupil center
            if let pupilCenter = calculatePupilCenter(pupilPoints) {
                Circle()
                    .fill(.red.opacity(0.9))
                    .frame(width: 10, height: 10)
                    .overlay(
                        Circle()
                            .stroke(.white.opacity(0.9), lineWidth: 2)
                            .frame(width: 10, height: 10)
                    )
                    .position(
                        x: pupilCenter.x * viewSize.width,
                        y: (1.0 - pupilCenter.y) * viewSize.height
                    )
                
                // Crosshair for precise pupil center
                Path { path in
                    let x = pupilCenter.x * viewSize.width
                    let y = (1.0 - pupilCenter.y) * viewSize.height
                    
                    path.move(to: CGPoint(x: x - 5, y: y))
                    path.addLine(to: CGPoint(x: x + 5, y: y))
                    path.move(to: CGPoint(x: x, y: y - 5))
                    path.addLine(to: CGPoint(x: x, y: y + 5))
                }
                .stroke(.white.opacity(0.9), lineWidth: 1)
            }
        }
    }
    
    private func calculatePupilCenter(_ points: [CGPoint]) -> CGPoint? {
        guard !points.isEmpty else { return nil }
        
        let avgX = points.map(\.x).reduce(0, +) / Double(points.count)
        let avgY = points.map(\.y).reduce(0, +) / Double(points.count)
        
        return CGPoint(x: avgX, y: avgY)
    }
}

struct EyeCenterView: View {
    let leftPupil: [CGPoint]
    let rightPupil: [CGPoint]
    let face: VNFaceObservation
    let viewSize: CGSize
    
    var body: some View {
        Group {
            if let leftCenter = calculateCenter(leftPupil),
               let rightCenter = calculateCenter(rightPupil) {
                
                // Line connecting both pupils
                Path { path in
                    path.move(to: CGPoint(
                        x: leftCenter.x * viewSize.width,
                        y: (1.0 - leftCenter.y) * viewSize.height
                    ))
                    path.addLine(to: CGPoint(
                        x: rightCenter.x * viewSize.width,
                        y: (1.0 - rightCenter.y) * viewSize.height
                    ))
                }
                .stroke(.cyan.opacity(0.8), lineWidth: 2)
                
                // Center point between both pupils
                let centerX = (leftCenter.x + rightCenter.x) / 2
                let centerY = (leftCenter.y + rightCenter.y) / 2
                
                Circle()
                    .fill(.cyan.opacity(0.8))
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(.black.opacity(0.8), lineWidth: 2)
                            .frame(width: 12, height: 12)
                    )
                    .position(
                        x: centerX * viewSize.width,
                        y: (1.0 - centerY) * viewSize.height
                    )
            }
        }
    }
    
    private func calculateCenter(_ points: [CGPoint]) -> CGPoint? {
        guard !points.isEmpty else { return nil }
        
        let avgX = points.map(\.x).reduce(0, +) / Double(points.count)
        let avgY = points.map(\.y).reduce(0, +) / Double(points.count)
        
        return CGPoint(x: avgX, y: avgY)
    }
}

struct AdditionalFaceLandmarksView: View {
    let landmarks: VNFaceLandmarks2D
    let face: VNFaceObservation
    let viewSize: CGSize
    
    var body: some View {
        Group {
            // Nose
            if let nose = landmarks.nose {
                NoseLandmarkView(nosePoints: nose.normalizedPoints, viewSize: viewSize)
            }
            
            // Lips
            if let outerLips = landmarks.outerLips {
                LipLandmarkView(lipPoints: outerLips.normalizedPoints, viewSize: viewSize, color: .pink)
            }
            
            if let innerLips = landmarks.innerLips {
                LipLandmarkView(lipPoints: innerLips.normalizedPoints, viewSize: viewSize, color: .red)
            }
            
            // Eyebrows
            if let leftEyebrow = landmarks.leftEyebrow {
                EyebrowLandmarkView(eyebrowPoints: leftEyebrow.normalizedPoints, viewSize: viewSize, color: .brown)
            }
            
            if let rightEyebrow = landmarks.rightEyebrow {
                EyebrowLandmarkView(eyebrowPoints: rightEyebrow.normalizedPoints, viewSize: viewSize, color: .brown)
            }
        }
    }
}

struct NoseLandmarkView: View {
    let nosePoints: [CGPoint]
    let viewSize: CGSize
    
    var body: some View {
        Group {
            // Nose outline
            Path { path in
                guard !nosePoints.isEmpty else { return }
                
                path.move(to: CGPoint(
                    x: nosePoints[0].x * viewSize.width,
                    y: (1.0 - nosePoints[0].y) * viewSize.height
                ))
                
                for point in nosePoints.dropFirst() {
                    path.addLine(to: CGPoint(
                        x: point.x * viewSize.width,
                        y: (1.0 - point.y) * viewSize.height
                    ))
                }
            }
            .stroke(.orange, lineWidth: 1)
            
            // Nose tip
            if let noseTip = nosePoints.first {
                Circle()
                    .fill(.orange)
                    .frame(width: 4, height: 4)
                    .position(
                        x: noseTip.x * viewSize.width,
                        y: (1.0 - noseTip.y) * viewSize.height
                    )
            }
        }
    }
}

struct LipLandmarkView: View {
    let lipPoints: [CGPoint]
    let viewSize: CGSize
    let color: Color
    
    var body: some View {
        Path { path in
            guard !lipPoints.isEmpty else { return }
            
            path.move(to: CGPoint(
                x: lipPoints[0].x * viewSize.width,
                y: (1.0 - lipPoints[0].y) * viewSize.height
            ))
            
            for point in lipPoints.dropFirst() {
                path.addLine(to: CGPoint(
                    x: point.x * viewSize.width,
                    y: (1.0 - point.y) * viewSize.height
                ))
            }
            
            path.closeSubpath()
        }
        .stroke(color, lineWidth: 1)
    }
}

struct EyebrowLandmarkView: View {
    let eyebrowPoints: [CGPoint]
    let viewSize: CGSize
    let color: Color
    
    var body: some View {
        Path { path in
            guard !eyebrowPoints.isEmpty else { return }
            
            path.move(to: CGPoint(
                x: eyebrowPoints[0].x * viewSize.width,
                y: (1.0 - eyebrowPoints[0].y) * viewSize.height
            ))
            
            for point in eyebrowPoints.dropFirst() {
                path.addLine(to: CGPoint(
                    x: point.x * viewSize.width,
                    y: (1.0 - point.y) * viewSize.height
                ))
            }
        }
        .stroke(color, lineWidth: 1)
    }
}

struct HandOverlayView: View {
    let hand: VNHumanHandPoseObservation
    let viewSize: CGSize
    
    var body: some View {
        Group {
            // Hand landmarks
            if let wrist = try? hand.recognizedPoint(.wrist),
               let indexTip = try? hand.recognizedPoint(.indexTip),
               let thumbTip = try? hand.recognizedPoint(.thumbTip) {
                
                // Wrist
                Circle()
                    .fill(.blue)
                    .frame(width: 8, height: 8)
                    .position(
                        x: wrist.location.x * viewSize.width,
                        y: (1.0 - wrist.location.y) * viewSize.height
                    )
                
                // Index finger tip
                Circle()
                    .fill(.orange)
                    .frame(width: 6, height: 6)
                    .position(
                        x: indexTip.location.x * viewSize.width,
                        y: (1.0 - indexTip.location.y) * viewSize.height
                    )
                
                // Thumb tip
                Circle()
                    .fill(.purple)
                    .frame(width: 6, height: 6)
                    .position(
                        x: thumbTip.location.x * viewSize.width,
                        y: (1.0 - thumbTip.location.y) * viewSize.height
                    )
                
                // Pinch distance indicator
                let distance = sqrt(pow(indexTip.location.x - thumbTip.location.x, 2) + 
                                  pow(indexTip.location.y - thumbTip.location.y, 2))
                let isPinching = distance < 0.03
                
                if isPinching {
                    Circle()
                        .stroke(.green, lineWidth: 3)
                        .frame(width: 20, height: 20)
                        .position(
                            x: (indexTip.location.x + thumbTip.location.x) / 2 * viewSize.width,
                            y: (1.0 - (indexTip.location.y + thumbTip.location.y) / 2) * viewSize.height
                        )
                }
            }
        }
    }
}

struct CameraBackgroundView: NSViewRepresentable {
    let previewLayer: AVCaptureVideoPreviewLayer
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        
        previewLayer.frame = view.bounds
        view.layer?.addSublayer(previewLayer)
        
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        previewLayer.frame = nsView.bounds
    }
}

#Preview {
    ZStack {
        Color.black
        TrackingOverlayView(faceObservation: nil, handObservation: nil, viewSize: CGSize(width: 400, height: 300), previewLayer: nil)
    }
    .frame(width: 400, height: 300)
}
