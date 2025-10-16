//
//  DebugInfoView.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import SwiftUI

struct DebugInfoView: View {
    let systemState: SystemState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tracking Debug")
                .font(.headline)
                .foregroundColor(.primary)
            
            Group {
                HStack {
                    Text("Gaze Position:")
                        .font(.caption)
                    Spacer()
                    Text("(\(String(format: "%.2f", systemState.gaze.position.x)), \(String(format: "%.2f", systemState.gaze.position.y)))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Gaze Confidence:")
                        .font(.caption)
                    Spacer()
                    Text("\(String(format: "%.1f%%", systemState.gaze.confidence * 100))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Gaze Tracking:")
                        .font(.caption)
                    Spacer()
                    Text(systemState.gaze.isTracking ? "✓" : "✗")
                        .font(.caption)
                        .foregroundColor(systemState.gaze.isTracking ? .green : .red)
                }
                
                Divider()
                
                HStack {
                    Text("Hand Position:")
                        .font(.caption)
                    Spacer()
                    Text("(\(String(format: "%.2f", systemState.hand.position.x)), \(String(format: "%.2f", systemState.hand.position.y)))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Hand Confidence:")
                        .font(.caption)
                    Spacer()
                    Text("\(String(format: "%.1f%%", systemState.hand.confidence * 100))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Pinching:")
                        .font(.caption)
                    Spacer()
                    Text(systemState.hand.isPinching ? "✓" : "✗")
                        .font(.caption)
                        .foregroundColor(systemState.hand.isPinching ? .green : .red)
                }
                
                if systemState.hand.isPinching {
                    HStack {
                        Text("Pinch Duration:")
                            .font(.caption)
                        Spacer()
                        Text("\(String(format: "%.1fs", systemState.hand.pinchDuration))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack {
                    Text("Scrolling:")
                        .font(.caption)
                    Spacer()
                    Text(systemState.hand.isScrolling ? "✓" : "✗")
                        .font(.caption)
                        .foregroundColor(systemState.hand.isScrolling ? .green : .red)
                }
            }
            
            Divider()
            
            HStack {
                Text("Calibrated:")
                    .font(.caption)
                Spacer()
                Text(systemState.isCalibrated ? "✓" : "✗")
                    .font(.caption)
                    .foregroundColor(systemState.isCalibrated ? .green : .red)
            }
            
            HStack {
                Text("System Tracking:")
                    .font(.caption)
                Spacer()
                Text(systemState.isTracking ? "✓" : "✗")
                    .font(.caption)
                    .foregroundColor(systemState.isTracking ? .green : .red)
            }
        }
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    DebugInfoView(systemState: SystemState.initial)
        .frame(width: 200)
}
