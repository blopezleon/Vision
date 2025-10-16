//
//  CameraPreviewView.swift
//  VisionOS Simulator
//
//  Created by Bernardo Lopez on 10/15/25.
//

import SwiftUI
import AVFoundation

struct CameraPreviewView: NSViewRepresentable {
    let previewLayer: AVCaptureVideoPreviewLayer?
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        
        if let previewLayer = previewLayer {
            previewLayer.frame = view.bounds
            view.layer?.addSublayer(previewLayer)
        }
        
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        if let previewLayer = previewLayer {
            previewLayer.frame = nsView.bounds
        }
    }
}

#Preview {
    CameraPreviewView(previewLayer: nil)
        .frame(width: 400, height: 300)
}
