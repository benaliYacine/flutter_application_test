import 'dart:io';
import 'package:android_intent_plus/android_intent.dart';
import 'package:url_launcher/url_launcher.dart';

/// Launches Scene Viewer with a 3D model (glTF/GLB) for AR visualization
/// 
/// [modelUrl] - The URL to the glTF or GLB 3D model
/// 
/// Throws an exception if Scene Viewer cannot be launched
Future<void> launchSceneViewer(String modelUrl) async {
  if (!Platform.isAndroid) {
    throw UnsupportedError('AR Scene Viewer is only available on Android');
  }

  try {
    // Construct the intent URL for Scene Viewer
    // mode=ar_preferred: Starts in AR mode, falls back to 3D if AR unavailable
    final intentUrl =
        'intent://arvr.google.com/scene-viewer/1.0?file=$modelUrl&mode=ar_preferred'
        '#Intent;'
        'scheme=https;'
        'package=com.google.android.googlequicksearchbox;'
        'action=android.intent.action.VIEW;'
        'S.browser_fallback_url=https://developers.google.com/ar;'
        'end;';

    final intent = AndroidIntent(
      action: 'android.intent.action.VIEW',
      data: intentUrl,
    );

    await intent.launch();
  } catch (e) {
    // If Scene Viewer fails, try a fallback URL launcher
    final sceneViewerUrl = Uri.parse(
      'https://arvr.google.com/scene-viewer/1.0?file=$modelUrl&mode=ar_preferred',
    );
    
    if (await canLaunchUrl(sceneViewerUrl)) {
      await launchUrl(
        sceneViewerUrl,
        mode: LaunchMode.externalApplication,
      );
    } else {
      throw Exception('Could not launch AR Scene Viewer. '
          'Make sure Google app is installed and AR services are available.');
    }
  }
}

/// Validates if a URL is a valid 3D model URL (glTF or GLB)
bool isValidModelUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  
  final path = uri.path.toLowerCase();
  return path.endsWith('.gltf') || path.endsWith('.glb');
}

