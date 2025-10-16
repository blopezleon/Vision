//
//  ContentView.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var coordinator = VisionCoordinator()
    @State private var selectedTab = 0
    @State private var showingCalibration = false
    
    var body: some View {
        NavigationSplitView {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "eye")
                        .font(.system(size: 48))
                        .foregroundColor(.accentColor)
                    
                    Text("Vision Pro Control")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("Gaze and gesture control for macOS")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top)
                
                // Status
                StatusView(systemState: coordinator.systemState)
                
                // Debug Info
                DebugInfoView(systemState: coordinator.systemState)
                
                // Controls
                VStack(spacing: 12) {
                    Button(coordinator.systemState.isTracking ? "Stop Tracking" : "Start Tracking") {
                        if coordinator.systemState.isTracking {
                            coordinator.shutdown()
                        } else {
                            Task {
                                await coordinator.initialize()
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    
                    HStack(spacing: 12) {
                        Button("Calibrate") {
                            showingCalibration = true
                        }
                        .buttonStyle(.bordered)
                        .disabled(!coordinator.systemState.isTracking)
                        
                        Button(coordinator.inputSynthesisService.isEnabled ? "Disable Input" : "Enable Input") {
                            coordinator.toggleInputSynthesis()
                        }
                        .buttonStyle(.bordered)
                        .disabled(!coordinator.systemState.isCalibrated)
                    }
                }
                
                Spacer()
            }
            .padding()
            .frame(width: 300)
        } detail: {
            GeometryReader { geometry in
                ZStack {
                    // Tracking overlays with camera background
                    if coordinator.systemState.isTracking {
                        TrackingOverlayView(
                            faceObservation: coordinator.cameraService.currentFaceObservation,
                            handObservation: coordinator.cameraService.currentHandObservation,
                            viewSize: geometry.size,
                            previewLayer: coordinator.cameraService.previewLayerView
                        )
                        
                        // Gaze reticle overlay
                        ReticleView(
                            position: coordinator.systemState.gaze.position,
                            gazeState: coordinator.systemState.gaze,
                            handState: coordinator.systemState.hand
                        )
                    } else {
                        // Show camera preview when not tracking
                        CameraPreviewView(previewLayer: coordinator.cameraService.previewLayerView)
                            .aspectRatio(16/9, contentMode: .fit)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.quaternary, lineWidth: 1)
                )
            }
        }
        .sheet(isPresented: $showingCalibration) {
            CalibrationView(coordinator: coordinator)
                .frame(minWidth: 1200, minHeight: 800)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            Task {
                await coordinator.initialize()
            }
        }
        .onDisappear {
            coordinator.shutdown()
        }
    }
}

#Preview {
    ContentView()
}
