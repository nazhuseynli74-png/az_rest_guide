import 'receipt_export_stub.dart'
    if (dart.library.html) 'receipt_export_web.dart' as impl;

Future<bool> downloadReceiptText(String filename, String content) {
  return impl.downloadReceiptText(filename, content);
}

Future<bool> printReceiptText(String title, String content) {
  return impl.printReceiptText(title, content);
}
