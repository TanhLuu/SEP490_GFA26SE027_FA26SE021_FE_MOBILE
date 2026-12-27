import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const _channel = MethodChannel('vn.bizconnect/payment-browser');

/// Opens the PayOS page in a browser tab over the app. The native side tells the browser which app
/// opened it, so PayOS can bring the person back without a tap; otherwise the tab opens plainly and
/// the return page offers a button.
Future<bool> openPaymentPage(Uri page) async {
  try {
    if (await _channel.invokeMethod<bool>('open', page.toString()) == true) return true;
  } on MissingPluginException {
    // Not an Android host.
  } on PlatformException {
    // The plain tab below still works.
  }
  return launchUrl(page, mode: LaunchMode.inAppBrowserView);
}
