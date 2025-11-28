import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:just_audio/just_audio.dart';
import 'dart:developer';
import 'gallery_page.dart';
import 'camera_page.dart';
import 'music_player_app.dart';
import 'ar_qr_scanner_page.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  // Ensure that plugin services are initialized so that 'availableCameras()'
  // can be called before 'runApp()'
  WidgetsFlutterBinding.ensureInitialized();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.example.flutter_application_test.audio',
    androidNotificationChannelName: 'Music playback',
    androidNotificationOngoing: true,
  );

  // Initialize background service (non-blocking, won't crash app if it fails)
  initializeService().catchError((error) {
    print('Background service initialization failed: $error');
    // Continue app startup even if background service fails
  });

  // Obtain a list of the available cameras on the device.
  try {
    cameras = await availableCameras();
  } catch (e) {
    print('Error getting cameras: $e');
  }

  runApp(const MyApp());
}

// Exercise 2: Initialize background service
Future<void> initializeService() async {
  try {
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode:
            false, // Changed to false to avoid foreground service type requirement
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  } catch (e) {
    print('Error configuring background service: $e');
    rethrow;
  }
}

// Required for iOS background service
@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

// Exercise 2: onStart function for background service
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  log('FLUTTER BACKGROUND SERVICE: ${DateTime.now()}');

  AudioPlayer? player;

  // Listen for commands from the app
  service.on('playAudio').listen((event) async {
    try {
      // Stop and dispose existing player if any
      if (player != null) {
        await player!.stop();
        await player!.dispose();
        player = null;
      }

      player = AudioPlayer();
      await player!.setAudioSource(AudioSource.asset('sounds/music.mp3'));
      await player!.play();
      log('Background service: Audio started');
    } catch (e) {
      log('Background service: Error playing audio: $e');
    }
  });

  // Listen for stop command
  service.on('stopAudio').listen((event) async {
    if (player != null) {
      await player!.stop();
      await player!.dispose();
      player = null;
      log('Background service: Audio stopped');
    }
  });

  // Stop service when done (Exercise 2, step 4)
  service.on('stopService').listen((event) async {
    if (player != null) {
      await player!.stop();
      await player!.dispose();
      player = null;
    }
    service.stopSelf();
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        // This is the theme of your application.
        //
        // TRY THIS: Try running your application with "flutter run". You'll see
        // the application has a purple toolbar. Then, without quitting the app,
        // try changing the seedColor in the colorScheme below to Colors.green
        // and then invoke "hot reload" (save your changes or press the "hot
        // reload" button in a Flutter-supported IDE, or press "r" if you used
        // the command line to start the app).
        //
        // Notice that the counter didn't reset back to zero; the application
        // state is not lost during the reload. To reset the state, use hot
        // restart instead.
        //
        // This works for code too, not just values: Most code changes can be
        // tested with just a hot reload.
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  // ----------------------------------
  double langle = 0.0;

  void rotate() {
    setState(() {
      // ----------------------------------
      langle += 3.14159 / 4; // π/4 radians li hiya 45 degrees
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        // Center is a layout widget. It takes a single child and positions it
        // in the middle of the parent.

        // ----------------------------------
        child: Transform.rotate(
          angle: langle,
          child: Image.asset('images/ball.png', width: 400, height: 400),
        ),
      ),

      // ----------------------------------
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "camera_button",
            onPressed: () {
              if (cameras.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CameraPage(camera: cameras.first),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No cameras available on this device'),
                  ),
                );
              }
            },
            tooltip: 'Open Camera',
            child: const Icon(Icons.camera_alt),
          ),
          const SizedBox(width: 16), // Space between buttons
          FloatingActionButton(
            heroTag: "next_page_button",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SecondPage()),
              );
            },
            tooltip: 'Next Page',
            child: const Icon(Icons.arrow_forward),
          ),
          const SizedBox(width: 16), // Space between buttons
          FloatingActionButton(
            heroTag: "rotate_button",
            onPressed: rotate,
            tooltip: 'Rotate Image',
            child: const Icon(Icons.rotate_right),
          ),
          const SizedBox(width: 16), // Space between buttons
          FloatingActionButton(
            heroTag: "music_player_button",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MusicPlayerApp()),
              );
            },
            tooltip: 'Open Music Player',
            child: const Icon(Icons.music_note),
          ),
          const SizedBox(width: 16), // Space between buttons
          FloatingActionButton(
            heroTag: "ar_scanner_button",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ArQrScannerPage()),
              );
            },
            tooltip: 'AR QR Scanner',
            child: const Icon(Icons.view_in_ar),
          ),
        ],
      ), // This trailing comma makes auto-formatting nicer for build methods.
    );
  }
}

// Second Page Widget
class SecondPage extends StatelessWidget {
  const SecondPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Second Page'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'next pagea',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GalleryPage()),
                );
              },
              icon: const Icon(Icons.photo_library),
              label: const Text('Open Photo Gallery'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: "go_back_button",
            onPressed: () {
              Navigator.pop(context); // Go back to the previous page
            },
            tooltip: 'Go Back',
            child: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 16),
          FloatingActionButton(
            heroTag: "open_gallery_button",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const GalleryPage()),
              );
            },
            tooltip: 'Open Photo Gallery',
            child: const Icon(Icons.photo_library),
          ),
        ],
      ),
    );
  }
}
