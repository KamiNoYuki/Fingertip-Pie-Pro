import 'package:url_launcher/url_launcher.dart';

enum ExternalLinkType { phone, qqGroup, url, email }

class ExternalLinkService {
  const ExternalLinkService();

  Future<bool> open(ExternalLinkType type, String target) async {
    final uri = switch (type) {
      ExternalLinkType.phone => Uri(
        scheme: 'tel',
        path: target.replaceAll(RegExp(r'[^+\d]'), ''),
      ),
      ExternalLinkType.qqGroup => Uri.parse(
        'mqqapi://card/show_pslcard?src_type=internal&version=1'
        '&uin=${Uri.encodeQueryComponent(target)}'
        '&card_type=group&source=qrcode',
      ),
      ExternalLinkType.url => Uri.parse(
        target.startsWith('www.') ? 'https://$target' : target,
      ),
      ExternalLinkType.email => Uri(scheme: 'mailto', path: target),
    };
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
