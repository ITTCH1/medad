import 'dart:html' as html;

Future<void> downloadImage(String url, {required String filename}) async {
  final anchor = html.AnchorElement(href: url)
    ..download = filename
    ..target = '_blank'
    ..rel = 'noopener'
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
}
