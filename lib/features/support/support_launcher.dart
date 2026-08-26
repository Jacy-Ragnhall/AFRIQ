import 'package:url_launcher/url_launcher.dart';

/// AFRIQ's customer-support channel: a WhatsApp Business chat.
///
/// The number is the Cameroon line in full international form (country code
/// 237, no '+'), which is what wa.me expects. A pre-filled message gives the
/// student a running start and tags where they came from.
abstract final class Support {
  /// WhatsApp Business number, international format without the leading '+'.
  static const String whatsAppNumber = '237679395637';

  /// Opens the support chat. Returns false when nothing on the device can open
  /// the link — no WhatsApp and no browser — so the caller can show a fallback.
  static Future<bool> openWhatsApp({String? message}) async {
    final query = (message == null || message.isEmpty)
        ? ''
        : '?text=${Uri.encodeComponent(message)}';
    final uri = Uri.parse('https://wa.me/$whatsAppNumber$query');
    if (!await canLaunchUrl(uri)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
