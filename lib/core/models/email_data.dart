/// Model class to hold email data with complete metadata
class EmailData {
  final String id;
  final String subject;
  final String from;
  final String snippet;
  final DateTime date;
  final bool hasAttachment;

  EmailData({
    required this.id,
    required this.subject,
    required this.from,
    required this.snippet,
    required this.date,
    required this.hasAttachment,
  });

  /// Extract sender name from email address (e.g., "John Doe <john@example.com>" -> "John Doe")
  String get senderName {
    final match = RegExp(r'^(.+?)\s*<').firstMatch(from);
    return match?.group(1) ?? from.split('@').first;
  }

  /// Extract sender email from format like "John Doe <john@example.com>"
  String get senderEmail {
    final match = RegExp(r'<(.+?)>').firstMatch(from);
    return match?.group(1) ?? from;
  }
}
