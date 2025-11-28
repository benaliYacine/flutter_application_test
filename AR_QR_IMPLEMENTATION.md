# AR QR Scanner Implementation

## Overview
This implementation adds an AR QR Scanner feature to your Flutter app, following the TP5 exercise requirements. The feature allows users to scan QR codes containing URLs to 3D models (glTF/GLB format) and view them in Augmented Reality using Google's Scene Viewer.

## Features Implemented

### 1. QR Code Scanner
- Uses `mobile_scanner` package for fast and reliable QR code scanning
- Custom overlay UI with scanning frame and corner indicators
- Flash toggle and camera flip functionality
- Error handling with user-friendly messages

### 2. AR 3D Model Viewer
- Integration with Google Scene Viewer for AR visualization
- URL validation for glTF/GLB files
- Beautiful and intuitive UI with clear instructions
- Informative cards explaining how the feature works and requirements

### 3. Architecture
The implementation follows a clean, modular architecture:

```
lib/
├── ar_qr_scanner_page.dart    # Main AR page with UI
├── qr_scanner_page.dart       # QR code scanning page
├── model_launcher.dart        # Utility for launching Scene Viewer
└── main.dart                  # Updated with AR button
```

## Changes Made

### 1. Dependencies Added (pubspec.yaml)
```yaml
mobile_scanner: ^5.2.3        # QR code scanning
android_intent_plus: ^5.1.0   # Android Intent integration
url_launcher: ^6.3.1          # URL launching fallback
```

### 2. Android Configuration

#### AndroidManifest.xml
- Added `INTERNET` permission
- Added camera feature declaration
- Added ARCore metadata (optional mode)

#### build.gradle.kts
- Set `minSdkVersion = 24` (required for AR apps)

### 3. New Files Created

#### `model_launcher.dart`
Utility functions for:
- Launching Scene Viewer with 3D model URLs
- Validating model URLs (glTF/GLB)
- Fallback URL launching if Intent fails

#### `qr_scanner_page.dart`
Full-featured QR scanner with:
- Camera preview with MobileScanner widget
- Custom overlay painting for scanning area
- Flash and camera switching
- Automatic navigation back with scanned value

#### `ar_qr_scanner_page.dart`
Main AR page featuring:
- Beautiful UI with clear instructions
- Scanned URL display with validation
- "View in AR" button
- Information cards explaining the feature
- Requirements list

### 4. Home Screen Integration
Added a new FloatingActionButton on the home screen with:
- AR icon (`Icons.view_in_ar`)
- Navigation to AR QR Scanner page
- Consistent with other feature buttons

## How to Use

1. **Launch the App**: Open the Flutter app
2. **Navigate to AR**: Tap the AR button (view_in_ar icon) on the home screen
3. **Scan QR Code**: Tap "Scan QR Code" button
4. **Point at QR**: Point your camera at a QR code containing a 3D model URL
5. **View in AR**: After scanning, tap "View in AR" to launch Scene Viewer
6. **Experience AR**: Interact with the 3D model in augmented reality!

## Requirements for Users

- Android device with ARCore support
- Google app installed (for Scene Viewer)
- Internet connection
- Camera permission granted
- 3D model URL (glTF or GLB format)

## Testing

To test the implementation:

1. Create a QR code with a 3D model URL. Example URLs:
   - `https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Duck/glTF-Binary/Duck.glb`
   - `https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/BoxAnimated/glTF-Binary/BoxAnimated.glb`

2. Run the app:
   ```bash
   cd flutter_application_test
   flutter run
   ```

3. Grant camera permissions when prompted
4. Scan the QR code
5. Tap "View in AR"

## Improvements Made Over Base Requirements

1. **Better UX**: 
   - Clear visual feedback for valid/invalid URLs
   - Loading states during AR launch
   - Informative cards with instructions

2. **Enhanced Scanner**:
   - Custom overlay with corner indicators
   - Flash and camera switching
   - Error handling with helpful messages

3. **Validation**:
   - URL validation before allowing AR launch
   - File extension checking (.gltf, .glb)

4. **Error Handling**:
   - Graceful fallback if Scene Viewer fails
   - User-friendly error messages
   - Clear indication of missing requirements

## Notes

- The app uses ARCore in "optional" mode, meaning it works even on devices without AR support
- Scene Viewer will fall back to 3D view if AR is not available
- The implementation follows Flutter best practices with proper state management
- All code is well-documented with comments

## Future Enhancements (Optional)

If you want to extend this feature further:

1. **History**: Save scanned URLs using `shared_preferences`
2. **Preview**: Add 3D model preview using `model_viewer_plus`
3. **Native AR Check**: Implement MethodChannel to check ARCore availability before launching
4. **Custom Models**: Allow users to enter URLs manually
5. **Favorites**: Let users save favorite models

