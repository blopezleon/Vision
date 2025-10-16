//
//  StatusView.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import SwiftUI

struct StatusView: View {
    let systemState: SystemState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if systemState.gaze.isTracking {
                HStack {
                    Text("Gaze")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "%.1f%%", systemState.gaze.confidence * 100))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            if systemState.hand.confidence > 0 {
                HStack {
                    Text("Hand")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "%.1f%%", systemState.hand.confidence * 100))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            if systemState.hand.isPinching {
                HStack {
                    Text("Pinch")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(String(format: "%.1fs", systemState.hand.pinchDuration))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
    
    private var statusColor: Color {
        if !systemState.isTracking {
            return .red
        } else if !systemState.isCalibrated {
            return .orange
        } else if systemState.gaze.isTracking && systemState.gaze.confidence > 0.3 {
            return .green
        } else {
            return .yellow
        }
    }
    
    private var statusText: String {
        if !systemState.isTracking {
            return "Not Tracking"
        } else if !systemState.isCalibrated {
            return "Needs Calibration"
        } else if systemState.gaze.isTracking && systemState.gaze.confidence > 0.3 {
            return "Tracking Active"
        } else {
            return "Looking for Face"
        }
    }
}

#Preview {
    StatusView(systemState: SystemState.initial)
        .frame(width: 150)
}
