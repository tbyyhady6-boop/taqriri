import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Home()));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  final web = WebViewController();

  @override
  void initState() {
    super.initState();
    web
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('Saver', onMessageReceived: (m) async {
        final j = jsonDecode(m.message);
        final f = File('${(await getTemporaryDirectory()).path}/${j['n']}');
        await f.writeAsBytes(base64Decode(j['d']));
        await Share.shareXFiles([XFile(f.path)]);
      })
      ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) {
        if (r.url.startsWith('tel:')) {
          launchUrl(Uri.parse(r.url));
          return NavigationDecision.prevent;
        }
        return NavigationDecision.navigate;
      }));
    (web.platform as AndroidWebViewController).setOnShowFileSelector((p) async {
      final picker = ImagePicker();
      final files = p.mode == FileSelectorMode.openMultiple
          ? await picker.pickMultiImage()
          : [await picker.pickImage(source: ImageSource.gallery)].nonNulls.toList();
      return files.map((x) => Uri.file(x.path).toString()).toList();
    });
    web.loadFlutterAsset('assets/index.html');
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final home = await web.runJavaScriptReturningResult(
              "document.querySelector('nav button.on')?.textContent=='القوالب' && !document.querySelector('#pv') && !document.querySelector('[data-k]')");
          if ('$home' == 'true') {
            SystemNavigator.pop();
          } else {
            web.runJavaScript("go('home')");
          }
        },
        child: Scaffold(backgroundColor: const Color(0xFF06384B), body: SafeArea(child: WebViewWidget(controller: web))),
      );
}
