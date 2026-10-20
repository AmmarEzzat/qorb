import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' as intl;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../features/view_model/record_model.dart';

class PrescriptionPrintHelper {
  /// Opens print preview & print dialog directly, or shares PDF as fallback
  static Future<void> printPrescription(BuildContext context,
      RecordModel record) async {
    try {
      final pdfBytes = await generatePrescriptionPdf(record);

      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdfBytes,
          name: 'Qorb_Prescription_${record.patientName}.pdf',
        );
      } catch (e) {
        debugPrint(
            "Printing.layoutPdf failed: $e. Falling back to sharePdf...");
        await Printing.sharePdf(
          bytes: pdfBytes,
          filename: 'Qorb_Prescription_${record.patientName}.pdf',
        );
      }
    } catch (e, stack) {
      debugPrint("Print Error: $e");
      debugPrintStack(stackTrace: stack);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'تعذر فتح الطباعة المباشرة. اضغط لمشاركة التقرير PDF: $e'),
            action: SnackBarAction(
              label: 'مشاركة PDF',
              textColor: Colors.amber,
              onPressed: () => sharePrescriptionPdf(context, record),
            ),
            duration: const Duration(seconds: 8),
            backgroundColor: Colors.red.shade900,
          ),
        );
      }
    }
  }

  /// Directly shares/saves the PDF file
  static Future<void> sharePrescriptionPdf(BuildContext context,
      RecordModel record) async {
    try {
      final pdfBytes = await generatePrescriptionPdf(record);
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'Qorb_Prescription_${record.patientName}.pdf',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر مشاركة الروشتة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Generates the A4 Framed Prescription PDF Bytes safely
  static Future<Uint8List> generatePrescriptionPdf(RecordModel record) async {
    final pdf = pw.Document();

    // Load Local Arabic Font (Cairo Font) FIRST (Offline & Fast)
    pw.Font font;
    pw.Font boldFont;

    try {
      final fontData =
      await rootBundle.load('assets/fonts/static/Cairo-Regular.ttf');
      font = pw.Font.ttf(fontData);
      final boldData =
      await rootBundle.load('assets/fonts/static/Cairo-Bold.ttf');
      boldFont = pw.Font.ttf(boldData);
    } catch (_) {
      try {
        font = await PdfGoogleFonts.cairoRegular();
        boldFont = await PdfGoogleFonts.cairoBold();
      } catch (_) {
        font = pw.Font.helvetica();
        boldFont = pw.Font.helveticaBold();
      }
    }

    // Try loading Qorb Logo Image
    pw.ImageProvider? qorbLogo;
    try {
      final logoData = await rootBundle.load('assets/images/qorb icon.png');
      qorbLogo = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (_) {}

    final formattedDate =
    intl.DateFormat('dd/MM/yyyy - hh:mm a').format(record.date);

    final recordId = record.id.isNotEmpty
        ? record.id
        .substring(0, record.id.length > 8 ? 8 : record.id.length)
        .toUpperCase()
        : "1001";

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(16),
        build: (pw.Context context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Container(
              width: double.infinity,
              height: double.infinity,
              // Outer Decorative Frame Border
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: PdfColor.fromHex('#0B5345'),
                  width: 3,
                ),
              ),
              padding: const pw.EdgeInsets.all(6),
              child: pw.Container(
                width: double.infinity,
                height: double.infinity,
                // Inner Thin Frame Border
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: PdfColor.fromHex('#117A65'),
                    width: 1,
                  ),
                ),
                padding: const pw.EdgeInsets.all(16),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Header Row: Qorb Branding + Doctor Info
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        // Right: Qorb Logo & Title
                        pw.Row(
                          children: [
                            if (qorbLogo != null) ...[
                              pw.Container(
                                width: 45,
                                height: 45,
                                child: pw.Image(qorbLogo),
                              ),
                              pw.SizedBox(width: 10),
                            ],
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  "منصة قُرب الطبية",
                                  style: pw.TextStyle(
                                    font: boldFont,
                                    fontSize: 18,
                                    color: PdfColor.fromHex('#0B5345'),
                                  ),
                                ),
                                pw.Text(
                                  "Qorb Healthcare Platform",
                                  style: pw.TextStyle(
                                    font: font,
                                    fontSize: 10,
                                    color: PdfColor.fromHex('#555555'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Left: Doctor Info
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Text(
                              "د. ${record.doctorName}",
                              style: pw.TextStyle(
                                font: boldFont,
                                fontSize: 14,
                                color: PdfColor.fromHex('#0B5345'),
                              ),
                            ),
                            if (record.doctorSpecialization.isNotEmpty)
                              pw.Text(
                                record.doctorSpecialization,
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#666666'),
                                ),
                              ),
                            pw.Text(
                              "تاريخ الروشتة: $formattedDate",
                              style: pw.TextStyle(
                                font: font,
                                fontSize: 9,
                                color: PdfColor.fromHex('#888888'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    pw.SizedBox(height: 10),
                    pw.Divider(
                        color: PdfColor.fromHex('#0B5345'), thickness: 2),
                    pw.SizedBox(height: 8),

                    // Patient Info Box
                    pw.Container(
                      width: double.infinity,
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#F4F6F6'),
                        borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(6)),
                        border: pw.Border.all(
                            color: PdfColor.fromHex('#BDC3C7'), width: 1),
                      ),
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            "اسم المريض: ${record.patientName}",
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 12,
                              color: PdfColor.fromHex('#2C3E50'),
                            ),
                          ),
                          pw.Text(
                            "رقم الملف / الروشتة: #$recordId",
                            style: pw.TextStyle(
                              font: font,
                              fontSize: 10,
                              color: PdfColor.fromHex('#555555'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    pw.SizedBox(height: 10),

                    // Diagnosis & Report Section
                    if (record.diagnosis.isNotEmpty ||
                        record.notes.isNotEmpty) ...[
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromHex('#FEF9E7'),
                          border: pw.Border.all(
                              color: PdfColor.fromHex('#F1C40F'), width: 1),
                          borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            if (record.diagnosis.isNotEmpty)
                              pw.Text(
                                "التشخيص الطبي (Diagnosis): ${record
                                    .diagnosis}",
                                style: pw.TextStyle(
                                  font: boldFont,
                                  fontSize: 11,
                                  color: PdfColor.fromHex('#7D6608'),
                                ),
                              ),
                            if (record.notes.isNotEmpty) ...[
                              pw.SizedBox(height: 4),
                              pw.Text(
                                "تقرير/ملاحظات الطبيب: ${record.notes}",
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#555555'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 12),
                    ],

                    // Rx Symbol & Medicines Title
                    pw.Row(
                      children: [
                        pw.Text(
                          "Rx",
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 22,
                            color: PdfColor.fromHex('#0B5345'),
                          ),
                        ),
                        pw.SizedBox(width: 8),
                        pw.Text(
                          "الأدوية والوصفة الطبية (Prescription):",
                          style: pw.TextStyle(
                            font: boldFont,
                            fontSize: 12,
                            color: PdfColor.fromHex('#0B5345'),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),

                    // Medicines Table
                    _buildMedicinesTable(record.medicines, font, boldFont),

                    pw.SizedBox(height: 12),

                    // Required Tests & Scans
                    if (record.requiredTests.isNotEmpty ||
                        record.requiredScans.isNotEmpty) ...[
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromHex('#EBF5FB'),
                          border: pw.Border.all(
                              color: PdfColor.fromHex('#5DADE2'), width: 1),
                          borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            if (record.requiredTests.isNotEmpty)
                              pw.Text(
                                "الفحوصات/التحاليل المطلوبة: ${record
                                    .requiredTests.join(', ')}",
                                style: pw.TextStyle(
                                  font: boldFont,
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#1B4F72'),
                                ),
                              ),
                            if (record.requiredScans.isNotEmpty) ...[
                              pw.SizedBox(height: 4),
                              pw.Text(
                                "الأشعة المطلوبة: ${record.requiredScans.join(
                                    ', ')}",
                                style: pw.TextStyle(
                                  font: boldFont,
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#1B4F72'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 10),
                    ],

                    // Wound Care Section
                    if (record.hasWoundCare) ...[
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(8),
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromHex('#E8F8F5'),
                          border: pw.Border.all(
                              color: PdfColor.fromHex('#16A085'), width: 1),
                          borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "العناية بالجرح (Wound Care): تغيير الضمادة كل ${record.woundChangeDays} أيام",
                              style: pw.TextStyle(
                                font: boldFont,
                                fontSize: 10,
                                color: PdfColor.fromHex('#0E6655'),
                              ),
                            ),
                            if (record.woundCareInstructions.isNotEmpty) ...[
                              pw.SizedBox(height: 4),
                              pw.Text(
                                "تعليمات العناية بالجرح: ${record.woundCareInstructions}",
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#2C3E50'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 10),
                    ],

                    // Follow-Up Info
                    if (record.hasFollowUp) ...[
                      pw.Text(
                        "إرشادات المتابعة: إعادة الكشف بعد ${record
                            .followUpDays} أيام (${record.followUpNotes
                            .isNotEmpty
                            ? record.followUpNotes
                            : 'في الموعد المحدد'})",
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 10,
                          color: PdfColor.fromHex('#C0392B'),
                        ),
                      ),
                      pw.SizedBox(height: 10),
                    ],

                    pw.SizedBox(height: 20),

                    // Signature & Qorb Official Verification Stamp
                    pw.Divider(color: PdfColor.fromHex('#BDC3C7')),
                    pw.SizedBox(height: 6),

                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        // Verification Stamp
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [

                            pw.Row(
                              crossAxisAlignment: pw.CrossAxisAlignment.center,
                              children: [
                                pw.SvgImage(
                                  svg: '''
        <svg xmlns="http://www.w3.org/2000/svg"
             width="24" height="24" viewBox="0 0 24 24">
          <path
            d="M5 12.5 L9.5 17 L19 7"
            fill="none"
            stroke="#0B5345"
            stroke-width="2.5"
            stroke-linecap="round"
            stroke-linejoin="round"/>
        </svg>
      ''',
                                  width: 12,
                                  height: 12,
                                ),
                                pw.SizedBox(width: 4),
                                pw.Text(
                                  "وثيقة طبية مسجلة عبر منصة قُرب الطبية",
                                  style: pw.TextStyle(
                                    font: boldFont,
                                    fontSize: 9,
                                    color: PdfColor.fromHex('#0B5345'),
                                  ),
                                ),
                              ],
                            ),

                            pw.Text(
                              "Qorb Platform Official Electronic Prescription",
                              style: pw.TextStyle(
                                font: font,
                                fontSize: 8,
                                color: PdfColor.fromHex('#777777'),
                              ),
                            ),
                          ],
                        ),

                        // Doctor Signature Box
                        pw.Container(
                          width: 140,
                          alignment: pw.Alignment.center,
                          child: pw.Column(
                            children: [
                              pw.Text(
                                "توقيع الطبيب المعالج",
                                style: pw.TextStyle(
                                  font: boldFont,
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#0B5345'),
                                ),
                              ),
                              pw.SizedBox(height: 16),
                              pw.Text(
                                "د. ${record.doctorName}",
                                style: pw.TextStyle(
                                  font: font,
                                  fontSize: 10,
                                  color: PdfColor.fromHex('#333333'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    return pdf.save();
  }


  static pw.Widget _buildMedicinesTable(List<Map<String, dynamic>> medicines,
      pw.Font font,
      pw.Font boldFont,) {
    if (medicines.isEmpty) {
      return pw.Text(
        "لا توجد أدوية مكتوبة",
        style: pw.TextStyle(font: font, fontSize: 10),
      );
    }

    final headers = [
      "#",
      "اسم الدواء",
      "الجرعة وعدد المرات",
      "المدة",
      "التعليمات",
    ];

    return pw.Table(
      border: pw.TableBorder.all(
        color: PdfColor.fromHex('#BDC3C7'),
        width: 0.8,
      ),
      columnWidths: {
        0: const pw.FixedColumnWidth(22),
        1: const pw.FlexColumnWidth(2.5),
        2: const pw.FlexColumnWidth(2.2),
        3: const pw.FlexColumnWidth(1.5),
        4: const pw.FlexColumnWidth(2.5),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('#EAEDED'),
          ),
          children: headers.map((header) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Text(
                header,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 8,
                  color: PdfColor.fromHex('#0B5345'),
                ),
              ),
            );
          }).toList(),
        ),

        ...medicines
            .asMap()
            .entries
            .map((entry) {
          final index = entry.key + 1;
          final med = entry.value;

          final name = med['name'] ?? med['drugName'] ?? '-';
          final dose = med['dose'] ?? med['dosage'] ?? '-';
          final timing = med['timing'] ?? med['frequency'] ?? '';
          final duration = med['duration'] ?? '-';

// Read instructions from common field names.
          final instructions = med['instructions'] ??
              med['instruction'] ??
              med['notes'] ??
              med['directions'] ??
              '-';

          final doseAndTiming = timing
              .toString()
              .trim()
              .isNotEmpty
              ? 'الجرعة: $dose\nعدد المرات : $timing'
              : 'الجرعة: $dose';

          final rowColor = index.isEven
              ? PdfColor.fromHex('#F9F9F9')
              : PdfColors.white;

          pw.Widget cell(String value, {
            bool bold = false,
            pw.TextAlign align = pw.TextAlign.right,
          }) {
            return pw.Container(
              color: rowColor,
              padding: const pw.EdgeInsets.all(5),
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                value,
                textAlign: align,
                style: pw.TextStyle(
                  font: bold ? boldFont : font,
                  fontSize: 8,
                  lineSpacing: 2,
                ),
              ),
            );
          }

          return pw.TableRow(
            children: [
              cell(
                '$index',
                align: pw.TextAlign.center,
              ),
              cell(name.toString(), bold: true),
              cell(doseAndTiming),
              cell(duration.toString()),
              cell(instructions.toString()),
            ],
          );
        }),
      ],
    );
  }
}
