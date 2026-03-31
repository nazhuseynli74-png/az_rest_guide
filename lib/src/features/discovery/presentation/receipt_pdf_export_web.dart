// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:html' as html;
import 'dart:typed_data';

Future<bool> downloadReceiptPdf(String filename, Uint8List bytes) async {
  final blob = html.Blob([bytes], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..download = filename
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
  return true;
}

Future<bool> printReceiptPdf(Uint8List bytes) async {
  final blob = html.Blob([bytes], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final iframe = html.IFrameElement()
    ..style.position = 'fixed'
    ..style.right = '0'
    ..style.bottom = '0'
    ..style.width = '0'
    ..style.height = '0'
    ..style.border = '0'
    ..src = url;
  html.document.body?.append(iframe);
  await Future<void>.delayed(const Duration(milliseconds: 400));
  final frameWindow = iframe.contentWindow;
  if (frameWindow is html.Window) {
    frameWindow.print();
  } else {
    html.window.print();
  }
  Future<void>.delayed(const Duration(seconds: 1), () {
    iframe.remove();
    html.Url.revokeObjectUrl(url);
  });
  return true;
}
