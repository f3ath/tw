import 'package:url_launcher/url_launcher.dart';

Future<bool> openWebLink(Uri uri) async {
  try {
    return await launchUrl(uri);
  } on Exception {
    return false;
  }
}
