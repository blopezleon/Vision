# Vision Pro Style Control for macOS

A native macOS application that translates real-world hand gestures and eye gaze, captured by the MacBook's camera, into standard system inputs (mouse movement, clicks, scrolling) to emulate the intuitive Gaze-and-Pinch control scheme of Apple Vision Pro.

## Features

- **Gaze Tracking**: Real-time eye tracking using Vision Framework to control cursor position
- **Hand Gesture Recognition**: Pinch gestures for clicks and drags, hand movements for scrolling
- **System Input Synthesis**: Converts gaze and gestures into actual mouse events
- **Multi-point Calibration**: Robust calibration system for accurate gaze mapping
- **Visual Feedback**: Real-time reticle showing gaze position and gesture states
- **Camera Preview**: Live camera feed with overlay indicators

## Requirements

- macOS 15.6 or later
- MacBook with built-in FaceTime camera
- Camera and Accessibility permissions

## Installation

1. Clone or download this project
2. Open `VisionOS Simulator.xcodeproj` in Xcode
3. Build and run the project

## Setup and Usage

### 1. Permissions

When you first launch the app, you'll need to grant two permissions:

- **Camera Permission**: Required to capture video from your FaceTime camera
- **Accessibility Permission**: Required to synthesize mouse events and control the cursor

The app will guide you through granting these permissions.

### 2. Calibration

For accurate gaze tracking, you need to calibrate the system:

1. Click "Start Tracking" to begin camera capture
2. Click "Calibrate" to open the calibration interface
3. Follow the on-screen instructions to look at each calibration point
4. Complete all 5 calibration points for optimal accuracy

### 3. Using the System

Once calibrated:

1. Click "Enable Input" to activate gaze and gesture control
2. Look at different areas of your screen - the cursor will follow your gaze
3. Use pinch gestures to click:
   - **Quick pinch**: Single click
   - **Hold pinch**: Drag operation
4. Move your hand while not pinching to scroll

## Technical Architecture

### Core Components

- **CameraService**: Manages AVFoundation camera capture and video processing
- **GazeTrackingService**: Processes face landmarks to estimate gaze direction
- **HandTrackingService**: Detects hand poses and gestures
- **InputSynthesisService**: Converts tracking data into system mouse events
- **VisionCoordinator**: Orchestrates all services and manages state

### Vision Pipeline

1. **Video Capture**: AVCaptureSession captures video frames from FaceTime camera
2. **Dual Vision Processing**: 
   - VNDetectFaceLandmarksRequest for eye tracking
   - VNHandPoseRequest for hand gesture recognition
3. **Coordinate Mapping**: Maps normalized gaze coordinates to screen coordinates
4. **Input Synthesis**: Generates CGEvent mouse events

### Gesture Recognition

- **Pinch Detection**: Monitors distance between index finger tip and thumb tip
- **Tap vs Drag**: Duration-based classification (short pinch = tap, long pinch = drag)
- **Scroll Detection**: Hand movement without pinch gesture

## Calibration System

The calibration system uses a 5-point calibration process:

1. Top-left corner
2. Top-right corner  
3. Bottom-left corner
4. Bottom-right corner
5. Center point

This creates a mapping matrix that accounts for individual differences in eye movement patterns and head position.

## Visual Feedback

The reticle provides real-time feedback:

- **Blue**: Ready state (tracking active, no gesture)
- **Green**: Click detected (short pinch)
- **Red**: Drag state (long pinch)
- **Gray**: Not tracking or low confidence

## Performance Considerations

- Frame processing is limited to every 2nd frame for performance
- Smoothing algorithms reduce jitter in gaze and hand tracking
- Confidence thresholds filter out low-quality detections
- Efficient coordinate mapping minimizes computational overhead

## Troubleshooting

### Common Issues

1. **Poor Tracking Accuracy**
   - Ensure good lighting on your face
   - Recalibrate the system
   - Check that your face is clearly visible in the camera preview

2. **Gestures Not Working**
   - Ensure your hand is clearly visible to the camera
   - Check that Accessibility permissions are granted
   - Try adjusting your hand position relative to the camera

3. **Cursor Not Moving**
   - Verify camera permissions are granted
   - Check that gaze tracking is active (blue reticle)
   - Ensure you're looking at the screen, not away from it

### Performance Tips

- Close other camera-intensive applications
- Ensure good lighting conditions
- Keep your face and hands clearly visible to the camera
- Avoid rapid head movements during use

## Development

### Project Structure

```
VisionOS Simulator/
├── Models/
│   └── GazeState.swift          # State models for gaze and hand tracking
├── Services/
│   ├── CameraService.swift      # Camera capture and video processing
│   ├── GazeTrackingService.swift # Eye tracking and gaze estimation
│   ├── HandTrackingService.swift # Hand gesture recognition
│   ├── InputSynthesisService.swift # System input generation
│   └── VisionCoordinator.swift  # Main service coordinator
├── Views/
│   ├── CameraPreviewView.swift  # Camera preview component
│   ├── ReticleView.swift        # Gaze reticle overlay
│   ├── StatusView.swift         # System status display
│   └── CalibrationView.swift    # Calibration interface
├── Extensions/
│   └── NotificationNames.swift  # Custom notification names
└── ContentView.swift            # Main application interface
```

### Key Technologies

- **AVFoundation**: Camera capture and video processing
- **Vision Framework**: Face and hand landmark detection
- **Core Graphics**: System input event generation
- **SwiftUI**: User interface
- **Combine**: Reactive programming and state management

## Future Enhancements

- Support for multiple monitor setups
- Customizable gesture mappings
- Advanced calibration algorithms
- Performance optimization for older hardware
- Integration with accessibility features
- Support for additional gesture types

## License

This project is for educational and research purposes. Please ensure you comply with Apple's guidelines and terms of service when using system input synthesis features.

## Contributing

This is a demonstration project showcasing the capabilities of Vision Framework and system input synthesis on macOS. Feel free to explore the code and adapt it for your own projects.
