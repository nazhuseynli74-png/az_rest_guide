import 'dart:typed_data';

import 'receipt_pdf_export_stub.dart'
    if (dart.library.html) 'receipt_pdf_export_web.dart' as impl;

Future<bool> downloadReceiptPdf(String filename, Uint8List bytes) {
  return impl.downloadReceiptPdf(filename, bytes);
}

Future<bool> printReceiptPdf(Uint8List bytes) {
  return impl.printReceiptPdf(bytes);
}
