import 'package:googleapis/gmail/v1.dart';
import '../models/email_data.dart';

/// Helper class to parse Gmail Message objects into EmailData
class EmailParser {
  /// Extract EmailData from Gmail Message object
  static EmailData? parseMessage(Message message) {
    try {
      final headers = message.payload?.headers ?? [];

      // Extract subject
      final subject =
          headers
              .firstWhere(
                (h) => h.name?.toLowerCase() == 'subject',
                orElse: () =>
                    MessagePartHeader(name: 'subject', value: 'No Subject'),
              )
              .value ??
          'No Subject';

      // Extract from
      final from =
          headers
              .firstWhere(
                (h) => h.name?.toLowerCase() == 'from',
                orElse: () =>
                    MessagePartHeader(name: 'from', value: 'Unknown Sender'),
              )
              .value ??
          'Unknown Sender';

      // Extract date from headers (more accurate than internalDate)
      final dateStr = headers
          .firstWhere(
            (h) => h.name?.toLowerCase() == 'date',
            orElse: () => MessagePartHeader(name: 'date', value: ''),
          )
          .value;

      // Parse date - fallback to internalDate if header date parsing fails
      DateTime date;
      if (dateStr != null && dateStr.isNotEmpty) {
        try {
          date = DateTime.parse(dateStr);
        } catch (_) {
          // If parsing fails, use internalDate (milliseconds since epoch)
          date = message.internalDate != null
              ? DateTime.fromMillisecondsSinceEpoch(
                  int.parse(message.internalDate!),
                )
              : DateTime.now();
        }
      } else {
        date = message.internalDate != null
            ? DateTime.fromMillisecondsSinceEpoch(
                int.parse(message.internalDate!),
              )
            : DateTime.now();
      }

      // Check for attachments
      bool hasAttachment = false;
      final parts = message.payload?.parts ?? [];
      for (var part in parts) {
        if (part.filename != null &&
            part.filename!.isNotEmpty &&
            part.body?.attachmentId != null) {
          hasAttachment = true;
          break;
        }
      }

      return EmailData(
        id: message.id ?? '',
        subject: subject,
        from: from,
        snippet: message.snippet ?? '',
        date: date,
        hasAttachment: hasAttachment,
      );
    } catch (e) {
      print('[EmailParser] Error parsing message: $e');
      return null;
    }
  }
}
