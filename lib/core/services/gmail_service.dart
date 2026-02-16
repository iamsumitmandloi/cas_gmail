import 'dart:convert';
import 'dart:io';
import 'package:googleapis/gmail/v1.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:path_provider/path_provider.dart';

class GmailService {
  final AuthClient authClient;
  late final GmailApi _gmailApi;

  GmailService(this.authClient) {
    _gmailApi = GmailApi(authClient);
  }

  /// Search for CAS emails from CAMS or KFintech
  /// Returns list of messages with full metadata (subject, from, date, snippet)
  Future<List<Message>> searchCasEmails() async {
    try {
      // Broader query: Match domain instead of exact address, and lenient subject
      const query =
          '(from:camsonline.com OR from:kfintech.com) '
          'has:attachment filename:pdf';

      print(
        '\n[DEBUG] ------------------ GMAIL SEARCH START ------------------',
      );
      print('[DEBUG] Executing search with query: $query');

      final response = await _gmailApi.users.messages.list(
        'me',
        q: query,
        maxResults: 10, // Fetch last 10 emails
      );

      print('[DEBUG] Search API call completed.');
      print('[DEBUG] Result Size Estimate: ${response.resultSizeEstimate}');
      print('[DEBUG] Next Page Token: ${response.nextPageToken}');
      print('[DEBUG] Messages found count: ${response.messages?.length ?? 0}');

      // Fetch full details for each message
      final detailedMessages = <Message>[];
      if (response.messages != null && response.messages!.isNotEmpty) {
        print(
          '\n[DEBUG] Fetching detailed metadata for ${response.messages!.length} messages...',
        );

        for (var msg in response.messages!) {
          try {
            final detailedMsg = await _gmailApi.users.messages.get(
              'me',
              msg.id!,
              format: 'full', // Get full message with headers and body
            );
            detailedMessages.add(detailedMsg);

            // Extract and log key details
            final headers = detailedMsg.payload?.headers ?? [];
            final subject =
                headers
                    .firstWhere(
                      (h) => h.name?.toLowerCase() == 'subject',
                      orElse: () => MessagePartHeader(
                        name: 'subject',
                        value: 'No Subject',
                      ),
                    )
                    .value ??
                'No Subject';

            final from =
                headers
                    .firstWhere(
                      (h) => h.name?.toLowerCase() == 'from',
                      orElse: () =>
                          MessagePartHeader(name: 'from', value: 'Unknown'),
                    )
                    .value ??
                'Unknown';

            final date =
                headers
                    .firstWhere(
                      (h) => h.name?.toLowerCase() == 'date',
                      orElse: () => MessagePartHeader(name: 'date', value: ''),
                    )
                    .value ??
                '';

            print('\n[EMAIL ${detailedMessages.length}]');
            print('  ID: ${detailedMsg.id}');
            print('  From: $from');
            print('  Subject: $subject');
            print('  Date: $date');
            print('  Snippet: ${detailedMsg.snippet ?? "N/A"}');
            print('  Internal Date: ${detailedMsg.internalDate}');
          } catch (e) {
            print('[DEBUG] Error fetching details for message ${msg.id}: $e');
            // Still add the basic message if detailed fetch fails
            detailedMessages.add(msg);
          }
        }
      } else {
        print('[DEBUG] No messages returned by API for this query.');
      }
      print('[DEBUG] ------------------ GMAIL SEARCH END ------------------\n');

      return detailedMessages;
    } catch (e) {
      print('Error searching emails: $e');
      rethrow;
    }
  }

  /// Get message details (subject, snippet, internalDate)
  Future<Message> getMessageDetails(String messageId) async {
    return await _gmailApi.users.messages.get(
      'me',
      messageId,
      format: 'METADATA', // efficient, gets headers
    );
  }

  /// Download the PDF attachment from a message
  Future<File?> downloadCasAttachment(String messageId) async {
    try {
      print('\n[DEBUG] -------- DOWNLOADING ATTACHMENT ($messageId) --------');
      // 1. Get message with attachment info
      final message = await _gmailApi.users.messages.get(
        'me',
        messageId,
        format: 'full',
      );
      print('[DEBUG] Message details fetched. Snippet: ${message.snippet}');
      final parts = message.payload?.parts;

      if (parts == null) {
        print('[DEBUG] No parts found in message $messageId');
        return null;
      }

      // 2. Find the PDF attachment part
      final pdfPart = parts.firstWhere(
        (part) =>
            part.filename != null &&
            part.filename!.toLowerCase().endsWith('.pdf') &&
            part.body?.attachmentId != null,
        orElse: () => MessagePart(),
      );

      if (pdfPart.body?.attachmentId == null) {
        print('[DEBUG] No PDF part found in message $messageId');
        return null;
      }

      print(
        '[DEBUG] Found PDF part. Filename: ${pdfPart.filename}, Attachment ID: ${pdfPart.body!.attachmentId}',
      );

      // 3. Fetch the actual attachment data
      final attachment = await _gmailApi.users.messages.attachments.get(
        'me',
        messageId,
        pdfPart.body!.attachmentId!,
      );

      if (attachment.data == null) {
        print('[DEBUG] Attachment data is null!');
        return null;
      }

      print(
        '[DEBUG] Attachment data downloaded. Size: ${attachment.data!.length} bytes',
      );

      // 4. Save to temporary file
      final tempDir =
          await getTemporaryDirectory(); // Changed to getTemporaryDirectory as per original logic
      final file = File(
        '${tempDir.path}/${pdfPart.filename ?? "cas_statement.pdf"}',
      ); // Added default filename

      // Attachment data is Base64Url encoded
      await file.writeAsBytes(
        base64Url.decode(attachment.data!),
      ); // Changed to base64Url.decode
      print('[DEBUG] File saved to: ${file.path}');
      print('[DEBUG] -------- DOWNLOAD ATTACHMENT ($messageId) END --------\n');

      return file;
    } catch (e) {
      print('Error downloading attachment: $e');
      rethrow;
    }
  }
}
