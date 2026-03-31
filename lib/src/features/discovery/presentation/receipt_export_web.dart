// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:convert';
import 'dart:html' as html;

Future<bool> downloadReceiptText(String filename, String content) async {
  final bytes = utf8.encode(content);
  final blob = html.Blob([bytes], 'text/plain;charset=utf-8');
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

Future<bool> printReceiptText(String title, String content) async {
  final escapedTitle = const HtmlEscape().convert(title);
  final escapedBody = const HtmlEscape()
      .convert(content)
      .replaceAll('\n', '<br>');

  final iframe = html.IFrameElement()
    ..style.position = 'fixed'
    ..style.right = '0'
    ..style.bottom = '0'
    ..style.width = '0'
    ..style.height = '0'
    ..style.border = '0'
    ..srcdoc = '''
      <html>
        <head>
          <title>$escapedTitle</title>
          <style>
            body { font-family: Arial, sans-serif; padding: 24px; line-height: 1.5; color: #171717; }
            .sheet { max-width: 680px; margin: 0 auto; border: 1px solid #ddd; border-radius: 16px; padding: 24px; }
            h1 { font-size: 24px; margin-bottom: 16px; }
          </style>
        </head>
        <body>
          <div class="sheet">
            <h1>$escapedTitle</h1>
            <div>$escapedBody</div>
          </div>
        </body>
      </html>
    ''';

  html.document.body?.append(iframe);
  await Future<void>.delayed(const Duration(milliseconds: 300));
  final frameWindow = iframe.contentWindow;
  if (frameWindow is html.Window) {
    frameWindow.print();
  } else {
    html.window.print();
  }
  Future<void>.delayed(const Duration(seconds: 1), iframe.remove);
  return true;
}
