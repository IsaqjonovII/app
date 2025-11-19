import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/photo_monitor_service.dart';
import '../../../core/services/upload_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final PhotoMonitorService _photoMonitor = PhotoMonitorService();
  UploadService? _uploadService;
  bool _autoUploadEnabled = false;
  bool _hasPermission = false;
  String _serverUrl = AppConfig.serverUrl;
  bool _isProcessing = false;
  String _statusMessage = 'Ready';
  int _uploadedCount = 0;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _uploadService = UploadService(prefs);
    
    setState(() {
      _autoUploadEnabled = prefs.getBool(AppConfig.keyAutoUploadEnabled) ?? false;
      _serverUrl = prefs.getString(AppConfig.keyServerUrl) ?? AppConfig.serverUrl;
    });

    await _checkPermission();
    await _loadStats();
  }

  Future<void> _checkPermission() async {
    final hasPermission = await _photoMonitor.hasPermission();
    setState(() {
      _hasPermission = hasPermission;
    });
  }

  Future<void> _requestPermission() async {
    final granted = await _photoMonitor.requestPermission();
    if (granted) {
      setState(() {
        _hasPermission = true;
        _statusMessage = 'Permission granted';
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo permission is required for auto-upload'),
          ),
        );
      }
    }
  }

  Future<void> _toggleAutoUpload(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConfig.keyAutoUploadEnabled, value);
    
    setState(() {
      _autoUploadEnabled = value;
    });

    if (value) {
      // Background service will be implemented with foreground service
      setState(() {
        _statusMessage = 'Auto-upload enabled (manual mode for now)';
      });
    } else {
      setState(() {
        _statusMessage = 'Auto-upload disabled';
      });
    }
  }

  Future<void> _updateServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.keyServerUrl, url);
    
    if (_uploadService != null) {
      final isValid = await _uploadService!.testConnection(url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isValid ? 'Server connection successful' : 'Server connection failed'),
            backgroundColor: isValid ? Colors.green : Colors.red,
          ),
        );
      }
    }

    setState(() {
      _serverUrl = url;
    });
  }

  Future<void> _processPhotosNow() async {
    if (!_hasPermission) {
      await _requestPermission();
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Processing photos...';
    });

    try {
      final newPhotos = await _photoMonitor.getNewPhotos();
      setState(() {
        _pendingCount = newPhotos.length;
      });

      if (newPhotos.isEmpty) {
        setState(() {
          _statusMessage = 'No new photos found';
          _isProcessing = false;
        });
        return;
      }

      int uploaded = 0;
      for (final photo in newPhotos) {
        final filePath = await _photoMonitor.getPhotoPath(photo);
        if (filePath == null) continue;

        if (_uploadService != null && !await _uploadService!.isUploaded(filePath)) {
          final result = await _uploadService!.uploadPhoto(filePath);
          if (result.success) {
            uploaded++;
            setState(() {
              _uploadedCount++;
              _pendingCount--;
              _statusMessage = 'Uploaded $uploaded/${newPhotos.length} photos';
            });
          }
        }
      }

      setState(() {
        _statusMessage = 'Completed: $uploaded photos uploaded';
        _isProcessing = false;
      });

      await _loadStats();
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: ${e.toString()}';
        _isProcessing = false;
      });
    }
  }

  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final uploadedFiles = prefs.getStringList(AppConfig.keyUploadedPhotos) ?? [];
    setState(() {
      _uploadedCount = uploadedFiles.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Uploader'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(_statusMessage),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem('Uploaded', _uploadedCount.toString()),
                        _buildStatItem('Pending', _pendingCount.toString()),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Permission Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Permissions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _hasPermission ? 'Photo Access: Granted' : 'Photo Access: Not Granted',
                          style: TextStyle(
                            color: _hasPermission ? Colors.green : Colors.red,
                          ),
                        ),
                        if (!_hasPermission)
                          ElevatedButton(
                            onPressed: _requestPermission,
                            child: const Text('Grant'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Auto Upload Toggle
            Card(
              child: SwitchListTile(
                title: const Text('Auto Upload'),
                subtitle: const Text('Automatically upload new photos'),
                value: _autoUploadEnabled,
                onChanged: _hasPermission ? _toggleAutoUpload : null,
              ),
            ),
            const SizedBox(height: 16),

            // Server URL
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Server URL',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Enter server URL',
                        border: OutlineInputBorder(),
                      ),
                      controller: TextEditingController(text: _serverUrl),
                      onSubmitted: _updateServerUrl,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Manual Upload Button
            ElevatedButton.icon(
              onPressed: _isProcessing || !_hasPermission ? null : _processPhotosNow,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload),
              label: Text(_isProcessing ? 'Processing...' : 'Upload Now'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

