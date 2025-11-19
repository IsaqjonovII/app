import 'package:flutter/material.dart';

class UploadStatusWidget extends StatelessWidget {
  final bool isUploading;
  final int pendingCount;

  const UploadStatusWidget({
    super.key,
    required this.isUploading,
    required this.pendingCount,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(screenWidth * 0.04),
      color: isUploading ? Colors.blue.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
      child: Row(
        children: [
          if (isUploading) ...[
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: screenWidth * 0.03),
            const Text(
              'Uploading...',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ] else ...[
            const Icon(Icons.cloud_queue),
            SizedBox(width: screenWidth * 0.03),
            Text(
              'Pending: $pendingCount',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ],
      ),
    );
  }
}

