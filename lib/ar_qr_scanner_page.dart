import 'package:flutter/material.dart';
import 'qr_scanner_page.dart';
import 'model_launcher.dart';

/// AR QR Scanner Main Page
/// 
/// This is the main page for the AR feature where users can:
/// 1. Scan QR codes containing URLs to 3D models (glTF/GLB)
/// 2. View the scanned URL
/// 3. Launch Scene Viewer to view the model in AR
class ArQrScannerPage extends StatefulWidget {
  const ArQrScannerPage({super.key});

  @override
  State<ArQrScannerPage> createState() => _ArQrScannerPageState();
}

class _ArQrScannerPageState extends State<ArQrScannerPage> {
  String? _lastScannedUrl;
  bool _isLaunching = false;

  Future<void> _scanQrCode() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => const QrScannerPage(),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _lastScannedUrl = result;
      });

      // Show a success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('QR Code scanned successfully!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _viewInAr() async {
    if (_lastScannedUrl == null) return;

    setState(() {
      _isLaunching = true;
    });

    try {
      await launchSceneViewer(_lastScannedUrl!);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Launching AR Scene Viewer...'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error launching AR: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLaunching = false;
        });
      }
    }
  }

  void _clearUrl() {
    setState(() {
      _lastScannedUrl = null;
    });
  }

  Future<void> _enterUrlManually() async {
    final TextEditingController controller = TextEditingController();
    
    final String? url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter 3D Model URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'https://example.com/model.glb',
            labelText: 'URL',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    if (url != null && url.isNotEmpty && mounted) {
      setState(() {
        _lastScannedUrl = url;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('URL entered successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasValidUrl = _lastScannedUrl != null && 
                             isValidModelUrl(_lastScannedUrl!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AR QR Scanner'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            const Icon(
              Icons.view_in_ar,
              size: 80,
              color: Colors.blue,
            ),
            const SizedBox(height: 16),
            const Text(
              'AR 3D Model Viewer',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Scan a QR code containing a 3D model URL\nand view it in Augmented Reality',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 40),

            // Scan QR Code Button
            ElevatedButton.icon(
              onPressed: _scanQrCode,
              icon: const Icon(Icons.qr_code_scanner, size: 28),
              label: const Text(
                'Scan QR Code',
                style: TextStyle(fontSize: 18),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            
            // Manual URL Entry Button (for emulator testing)
            OutlinedButton.icon(
              onPressed: _enterUrlManually,
              icon: const Icon(Icons.edit, size: 20),
              label: const Text(
                'Enter URL Manually',
                style: TextStyle(fontSize: 16),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Scanned URL Display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasValidUrl ? Colors.green : Colors.grey,
                  width: 2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        hasValidUrl ? Icons.check_circle : Icons.link_off,
                        color: hasValidUrl ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Scanned URL:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (_lastScannedUrl != null)
                        IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: _clearUrl,
                          tooltip: 'Clear URL',
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_lastScannedUrl != null)
                    SelectableText(
                      _lastScannedUrl!,
                      style: TextStyle(
                        fontSize: 14,
                        color: hasValidUrl ? Colors.blue[700] : Colors.red,
                        fontFamily: 'monospace',
                      ),
                    )
                  else
                    const Text(
                      'No QR code scanned yet',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  if (_lastScannedUrl != null && !hasValidUrl)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning,
                            color: Colors.orange,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'URL must end with .gltf or .glb',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.orange[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // View in AR Button
            ElevatedButton.icon(
              onPressed: (hasValidUrl && !_isLaunching) ? _viewInAr : null,
              icon: _isLaunching
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(Icons.view_in_ar, size: 28),
              label: Text(
                _isLaunching ? 'Launching...' : 'View in AR',
                style: const TextStyle(fontSize: 18),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                backgroundColor: hasValidUrl ? Colors.green : Colors.grey,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

