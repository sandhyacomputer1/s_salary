// lib/features/employee/salary/utils/payslip_native_output.dart

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Android / iOS: opens the system Print dialog (it has "Save as PDF").
/// Replaces opening a file:// link, which Android blocks
/// (FileUriExposedException -> black screen).
class PayslipNativeOutput {
  static Future<void> printOrSave(String html, String fileName) async {
    await Printing.layoutPdf(
      name: fileName,
      format: PdfPageFormat.a4,
      onLayout: (format) => Printing.convertHtml(format: format, html: html),
    );
  }
}