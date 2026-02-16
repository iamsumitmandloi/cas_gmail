import 'package:cas_gmail/core/models/email_data.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Widget to display a single email item in Gmail-like style
class EmailListItem extends StatelessWidget {
  final EmailData email;
  final VoidCallback onTap;
  final VoidCallback onDownload;

  const EmailListItem({
    super.key,
    required this.email,
    required this.onTap,
    required this.onDownload,
  });

  /// Format date for display (e.g., "Feb 12" or "10:30 AM" if today)
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final emailDate = DateTime(date.year, date.month, date.day);

    if (emailDate == today) {
      // Show time if today
      return DateFormat.jm().format(date); // e.g., "10:30 AM"
    } else if (now.year == date.year) {
      // Show month and day if this year
      return DateFormat.MMMd().format(date); // e.g., "Feb 12"
    } else {
      // Show full date if older
      return DateFormat.yMMMd().format(date); // e.g., "Feb 12, 2025"
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade200, width: 1),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar/Icon
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.blue.shade100,
              child: Text(
                email.senderName.isNotEmpty
                    ? email.senderName[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Email content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sender and Date row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          email.senderName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        children: [
                          if (email.hasAttachment)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.attach_file,
                                size: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          Text(
                            _formatDate(email.date),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),

                  // Subject
                  Text(
                    email.subject,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),

                  // Snippet
                  Text(
                    email.snippet,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Download button
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.download_rounded),
              color: Colors.blue.shade700,
              onPressed: onDownload,
              tooltip: 'Download PDF',
            ),
          ],
        ),
      ),
    );
  }
}
