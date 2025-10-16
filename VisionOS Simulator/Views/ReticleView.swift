//
//  ReticleView.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import SwiftUI

struct ReticleView: View {
    let position: CGPoint
    let gazeState: GazeState
    let handState: HandState
    
    private var reticleColor: Color {
        if handState.isPinching {
            if handState.pinchDuration >= 0.3 {
                return .red // Drag state
            } else {
                return .green // Click state
            }
        } else if gazeState.isTracking && gazeState.confidence > 0.3 {
            return .blue // Ready state
        } else {
            return .gray // Not tracking
        }
    }
    
    private var reticleSize: CGFloat {
        if handState.isPinching {
            return 20
        } else {
            return 15
        }
    }
    
    private var screenSize: CGSize {
        guard let screen = NSScreen.main?.frame.size else {
            return CGSize(width: 1920, height: 1080)
        }
        return screen
    }
    
    var body: some View {
        ZStack {
            // Outer ring
            Circle()
                .stroke(reticleColor, lineWidth: 2)
                .frame(width: reticleSize + 10, height: reticleSize + 10)
                .opacity(0.6)
            
            // Inner circle
            Circle()
                .fill(reticleColor.opacity(0.3))
                .frame(width: reticleSize, height: reticleSize)
            
            // Center dot
            Circle()
                .fill(reticleColor)
                .frame(width: 4, height: 4)
        }
        .position(
            x: position.x * screenSize.width,
            y: (1.0 - position.y) * screenSize.height
        )
        .animation(.easeInOut(duration: 0.1), value: position)
        .animation(.easeInOut(duration: 0.2), value: reticleColor)
        .animation(.easeInOut(duration: 0.2), value: reticleSize)
    }
}

#Preview {
    ZStack {
        Color.black
        ReticleView(
            position: CGPoint(x: 0.5, y: 0.5),
            gazeState: GazeState(position: CGPoint(x: 0.5, y: 0.5), isTracking: true, confidence: 0.8),
            handState: HandState(isPinching: false, isScrolling: false, position: CGPoint(x: 0.5, y: 0.5), confidence: 0.0, pinchDuration: 0.0)
        )
    }
    .frame(width: 400, height: 300)
}
