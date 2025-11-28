# Simple Photo Gallery for Flutter Beginners

> **Perfect for learning Flutter!** This guide shows you how to build a simple photo gallery that displays photos from your phone.

## 📱 What We Built

A **professional photo gallery** that:

-   Shows all photos from your phone in a grid (like Instagram)
-   Lets you tap photos to see them full-screen with smooth zoom and pan
-   Provides pinch-to-zoom and double-tap gestures for better viewing
-   Handles permission requests simply
-   Works on both Android and iOS
-   Includes smooth hero animations between grid and full-screen view

## 🎯 Why This is Great for Learning

This gallery teaches you **real Flutter concepts** in a simple way:

-   **State Management**: How to show different screens (loading, photos, errors)
-   **Permissions**: How mobile apps ask for access to photos
-   **Navigation**: How to move between screens
-   **Async Programming**: How to wait for things that take time

## 🚀 Quick Setup

### Step 1: Add the Package

In your `pubspec.yaml` file, add:

```yaml
dependencies:
    flutter:
        sdk: flutter
    photo_manager: ^3.0.0
    photo_view: ^0.14.0
```

**Note**: We use two packages for this gallery:

-   `photo_manager`: For accessing device photos and handling permissions
-   `photo_view`: For smooth zoom, pan, and professional image viewing experience

### Why We Use photo_view

The `photo_view` package provides professional image viewing capabilities that would be complex to build from scratch:

-   **Smooth Zoom & Pan**: Pinch-to-zoom with smooth animations
-   **Gesture Handling**: Double-tap to zoom, pan when zoomed
-   **Memory Management**: Efficiently handles large images
-   **Hero Animations**: Smooth transitions between grid and full-screen
-   **Customizable**: Easy to style and configure
-   **Performance**: Optimized for smooth scrolling and viewing

### Step 2: Add Android Permissions

In `android/app/src/main/AndroidManifest.xml`, add these lines before the `<application>` tag:

```xml
<!-- Permissions for photo access -->
<!-- For Android 12 and below -->
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />

<!-- For Android 13+ (API 33+) -->
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED" />
```

**Important**: We only request the minimum permissions needed for a read-only photo gallery. We don't need:

-   `WRITE_EXTERNAL_STORAGE` (we're not saving photos)
-   `READ_MEDIA_VIDEO` (we're only showing images)
-   `ACCESS_MEDIA_LOCATION` (we're not using GPS data)
-   `INTERNET` (we're only accessing local photos)

### Step 3: Create the Gallery

Create `lib/gallery_page.dart` with this simple code:

```dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_view/photo_view.dart';

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  List<AssetEntity> _assets = [];
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    try {
      setState(() {
        _isLoading = true;
        _error = '';
      });

      // Simple permission check
      PermissionState permission = await PhotoManager.requestPermissionExtend();

      if (!permission.isAuth && permission != PermissionState.limited) {
        setState(() {
          _error = 'Permission needed to access photos. Please allow access in settings.';
          _isLoading = false;
        });
        return;
      }

      // Get all images from device
      final List<AssetEntity> assets = await PhotoManager.getAssetListPaged(
        type: RequestType.image,
        page: 0,
        pageCount: 1000,
      );

      if (assets.isEmpty) {
        setState(() {
          _error = 'No photos found on device.';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _assets = assets;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error loading photos: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _openSettings() async {
    await PhotoManager.openSetting();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Gallery'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            onPressed: _loadAssets,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading photos...'),
          ],
        ),
      );
    }

    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(
                _error,
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadAssets,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _openSettings,
                icon: const Icon(Icons.settings),
                label: const Text('Open Settings'),
              ),
            ],
          ),
        ),
      );
    }

    if (_assets.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No photos found',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return _buildPhotoGrid();
  }

  Widget _buildPhotoGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 1,
      ),
      itemCount: _assets.length,
      itemBuilder: (context, index) {
        final asset = _assets[index];
        return _buildPhotoThumbnail(asset, index);
      },
    );
  }

  Widget _buildPhotoThumbnail(AssetEntity asset, int index) {
    return GestureDetector(
      onTap: () => _showImagePreview(asset, index),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              FutureBuilder<Uint8List?>(
                future: asset.thumbnailData,
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data != null) {
                    return Image.memory(snapshot.data!, fit: BoxFit.cover);
                  } else if (snapshot.hasError) {
                    return Container(
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    );
                  } else {
                    return Container(
                      color: Colors.grey[200],
                      child: const CircularProgressIndicator(),
                    );
                  }
                },
              ),
              if (asset.type == AssetType.video)
                const Positioned(
                  bottom: 4,
                  right: 4,
                  child: Icon(
                    Icons.play_circle_filled,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImagePreview(AssetEntity asset, int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImagePreviewPage(assets: _assets, initialIndex: index),
      ),
    );
  }
}

class ImagePreviewPage extends StatefulWidget {
  final List<AssetEntity> assets;
  final int initialIndex;

  const ImagePreviewPage({
    super.key,
    required this.assets,
    required this.initialIndex,
  });

  @override
  State<ImagePreviewPage> createState() => _ImagePreviewPageState();
}

class _ImagePreviewPageState extends State<ImagePreviewPage> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_currentIndex + 1} of ${widget.assets.length}'),
      ),
      body: PageView.builder(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemCount: widget.assets.length,
        itemBuilder: (context, index) {
          final asset = widget.assets[index];
          return FutureBuilder<Uint8List?>(
            future: asset.originBytes,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data != null) {
                return PhotoView(
                  imageProvider: MemoryImage(snapshot.data!),
                  minScale: PhotoViewComputedScale.contained,
                  maxScale: PhotoViewComputedScale.covered * 2,
                  heroAttributes: PhotoViewHeroAttributes(tag: asset.id),
                  backgroundDecoration: const BoxDecoration(color: Colors.black),
                );
              } else if (snapshot.hasError) {
                return const Center(
                  child: Icon(
                    Icons.broken_image,
                    color: Colors.white,
                    size: 64,
                  ),
                );
              } else {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              }
            },
          );
        },
      ),
    );
  }
}
```

### Step 4: Add iOS Permissions (if building for iOS)

In `ios/Runner/Info.plist`, add this permission:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>This app needs access to photo library to display your images</string>
```

**Note**: We only need the read permission. We don't need `NSPhotoLibraryAddUsageDescription` since we're not saving photos.

### Step 5: Add Navigation

In your `main.dart`, add a button to open the gallery:

```dart
ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const GalleryPage()),
    );
  },
  icon: const Icon(Icons.photo_library),
  label: const Text('Open Photo Gallery'),
),
```

## 🎓 What You're Learning

### 1. **State Management** (The Heart of Flutter)

```dart
List<AssetEntity> _assets = [];  // List of photos
bool _isLoading = true;          // Are we loading?
String _error = '';              // Any errors?
```

**Why this matters**: Your app needs to remember what's happening. Are we loading photos? Do we have photos? Did something go wrong?

### 2. **setState()** (How to Update the Screen)

```dart
setState(() {
  _isLoading = false;  // Stop showing loading spinner
  _assets = photos;    // Show the photos
});
```

**What this does**: Tells Flutter "Hey, something changed, please redraw the screen!"

### 3. **async/await** (Waiting for Things)

```dart
Future<void> _loadAssets() async {
  // This takes time - we have to wait for:
  // 1. User to grant permission
  // 2. Phone to load photos
  // 3. Photos to be ready
}
```

**Why we need this**: Loading photos takes time. Without `async/await`, your app would freeze!

### 4. **Permission Handling** (Mobile App Requirement)

```dart
PermissionState permission = await PhotoManager.requestPermissionExtend();
if (!permission.isAuth) {
  // Show error message
}
```

**Why this matters**: Mobile phones protect your privacy. Apps can't access photos without permission.

## 🔄 How It Works

1. **App starts** → Shows loading spinner
2. **Asks for permission** → User allows or denies
3. **Loads photos** → Gets photos from phone
4. **Shows grid** → Displays photos in a grid
5. **User taps photo** → Shows full-screen preview

## 🎯 Key Flutter Concepts

### **StatefulWidget vs StatelessWidget**

-   **StatelessWidget**: Never changes (like a button)
-   **StatefulWidget**: Can change (like our gallery that loads photos)

### **FutureBuilder**

```dart
FutureBuilder<Uint8List?>(
  future: asset.thumbnailData,  // This takes time
  builder: (context, snapshot) {
    if (snapshot.hasData) {
      return Image.memory(snapshot.data!);  // Show image
    } else {
      return CircularProgressIndicator();   // Show loading
    }
  },
)
```

**What this does**: Shows a loading spinner while the image loads, then shows the image when ready.

### **GridView.builder**

```dart
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 3,  // 3 columns
  ),
  itemBuilder: (context, index) {
    return _buildPhotoThumbnail(asset, index);
  },
)
```

**Why this is smart**: Only creates widgets for visible photos. If you have 1000 photos, it doesn't create 1000 widgets at once!

### **PhotoView Configuration**

```dart
PhotoView(
  imageProvider: MemoryImage(snapshot.data!),
  minScale: PhotoViewComputedScale.contained,        // Minimum zoom level
  maxScale: PhotoViewComputedScale.covered * 2,      // Maximum zoom level (2x)
  heroAttributes: PhotoViewHeroAttributes(tag: asset.id), // Smooth transition
  backgroundDecoration: const BoxDecoration(color: Colors.black), // Black background
)
```

**What each property does**:

-   `minScale`: Ensures image fits on screen initially
-   `maxScale`: Allows zooming up to 2x the original size
-   `heroAttributes`: Creates smooth animation from grid to full-screen
-   `backgroundDecoration`: Black background for better image viewing

## 🚀 What You Can Add Next

### 1. **Share Photos**

```dart
// Add share functionality
IconButton(
  onPressed: () async {
    final file = await asset.file;
    await Share.shareXFiles([XFile(file!.path)]);
  },
  icon: const Icon(Icons.share),
)
```

### 2. **Search Photos**

```dart
// Add search bar
TextField(
  onChanged: (query) {
    // Filter photos based on search
  },
  decoration: InputDecoration(hintText: 'Search photos...'),
)
```

### 3. **Photo Albums**

```dart
// Show different albums
final albums = await PhotoManager.getAssetPathList(type: RequestType.image);
// Let user choose which album to view
```

## 🎉 Congratulations!

You've built a **professional photo gallery** that:

-   Works on real phones
-   Handles permissions properly with minimal required permissions
-   Shows photos in a beautiful grid
-   Provides smooth zoom, pan, and gesture controls
-   Includes hero animations for smooth transitions
-   Uses optimized packages for performance
-   Follows best practices for mobile app development

**This is exactly how professional Flutter apps work!** You now have a gallery that rivals commercial apps with smooth interactions and professional polish.

## 🧹 Project Cleanup Benefits

By removing unused packages and unnecessary permissions, your app now:

-   **🔒 Better Privacy**: Only requests minimum necessary permissions
-   **📱 Better User Trust**: Users see fewer permission requests
-   **⚡ Better Performance**: Smaller app size and faster build times
-   **🏪 App Store Ready**: Easier approval with minimal permissions
-   **🛡️ More Secure**: Reduced attack surface with fewer dependencies

## 🔧 Troubleshooting

### "Permission Denied" Error

-   Make sure you added the correct permissions in `AndroidManifest.xml` and `Info.plist`
-   Try going to Settings > Apps > Your App > Permissions
-   Make sure you're only requesting the minimum permissions needed

### "No Photos Found"

-   Make sure your phone has photos
-   Check if permission was granted

### App Crashes

-   Make sure you added both `photo_manager: ^3.0.0` and `photo_view: ^0.14.0` to `pubspec.yaml`
-   Run `flutter pub get` to install the packages
-   Make sure you removed any unused packages to avoid conflicts

### Image Viewing Issues

-   If zoom/pan doesn't work, make sure you're using `PhotoView` instead of `InteractiveViewer`
-   If hero animations don't work, ensure each `PhotoView` has a unique `tag` in `heroAttributes`
-   If images appear blurry when zoomed, check that you're using `asset.originBytes` for full resolution

## 📚 Next Steps

1. **Try the gallery** - Run it on your phone and see your photos!
2. **Experiment** - Try changing the grid size, colors, or layout
3. **Add features** - Try adding search, share, or filters
4. **Build your own app** - Use these concepts to create something unique!

**Remember**: Every complex Flutter app is just simple concepts like this, combined together. You've got this! 🚀
