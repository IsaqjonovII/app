import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/upload_bloc.dart';

class UploadProgressPage extends StatefulWidget {
  const UploadProgressPage({super.key});

  @override
  State<UploadProgressPage> createState() => _UploadProgressPageState();
}

class _UploadProgressPageState extends State<UploadProgressPage> {
  @override
  void initState() {
    super.initState();
    // Start uploading when page opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UploadBloc>().add(ProcessPendingUploadsEvent());
    });
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Progress'),
      ),
      body: BlocBuilder<UploadBloc, UploadState>(
        builder: (context, state) {
          final total = state.pendingUploads.length;
          final completed = state.pendingUploads.where((p) => p.status == 'completed').length;
          final pending = state.pendingUploads.where((p) => p.status == 'pending').length;
          final progress = total > 0 ? completed / total : 0.0;

          return Padding(
            padding: EdgeInsets.all(screenWidth * 0.05),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Progress Circle
                SizedBox(
                  width: screenWidth * 0.4,
                  height: screenWidth * 0.4,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 12,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${(progress * 100).toInt()}%',
                            style: TextStyle(
                              fontSize: screenWidth * 0.08,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '$completed / $total',
                            style: TextStyle(
                              fontSize: screenWidth * 0.04,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: screenHeight * 0.05),

                // Stats
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(screenWidth * 0.05),
                    child: Column(
                      children: [
                        _buildStatRow('Total Photos', state.totalPhotoCount.toString(), Icons.photo),
                        const Divider(),
                        _buildStatRow('New Detected', state.newPhotosDetected.toString(), Icons.add_photo_alternate),
                        const Divider(),
                        _buildStatRow('Pending Uploads', pending.toString(), Icons.cloud_queue),
                        const Divider(),
                        _buildStatRow('Completed', completed.toString(), Icons.check_circle),
                        const Divider(),
                        _buildStatRow('Total', total.toString(), Icons.list),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.03),

                // Status
                if (state.isUploading)
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(width: 16),
                      Text('Uploading...', style: TextStyle(fontSize: 16)),
                    ],
                  )
                else if (completed == total && total > 0)
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 32),
                      SizedBox(width: 16),
                      Text('Upload Complete!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),

                SizedBox(height: screenHeight * 0.03),

                // Current file being uploaded
                if (state.isUploading && state.pendingUploads.isNotEmpty)
                  Card(
                    color: Colors.blue.withValues(alpha: 0.1),
                    child: Padding(
                      padding: EdgeInsets.all(screenWidth * 0.04),
                      child: Row(
                        children: [
                          const Icon(Icons.cloud_upload, color: Colors.blue),
                          SizedBox(width: screenWidth * 0.03),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Uploading...',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  state.pendingUploads.first.fileName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

