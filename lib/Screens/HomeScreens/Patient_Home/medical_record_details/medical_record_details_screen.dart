import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:shafy/features/medication/medication_adherence_service.dart';
import 'package:shafy/features/view_model/record_model.dart';
import 'package:shafy/l10n/app_localizations.dart';
import 'package:shafy/utils/Colors.dart';
import 'package:shafy/utils/app_sizes.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_text_styles.dart';
import 'package:shafy/utils/medicine_adherence.dart';
import 'package:shafy/utils/prescription_print_helper.dart';
import 'package:url_launcher/url_launcher.dart';


class MedicalRecordDetailsScreen extends StatefulWidget {
  static const String route = "MedicalRecordDetailsScreen";
  const MedicalRecordDetailsScreen({super.key});

  @override
  State<MedicalRecordDetailsScreen> createState() =>
      _MedicalRecordDetailsScreenState();

}

class _MedicalRecordDetailsScreenState
    extends State<MedicalRecordDetailsScreen> {
  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: 'MedicalRecordDetailsScreen',
      screenClass: 'MedicalRecordDetailsScreen',
    );
  }

  RecordModel? record;
  bool _initialized = false;
  bool _uploading = false;
AppLocalizations get l10n => AppLocalizations.of(context)!;
  static const String _cloudName = 'cpxfdl2y';
  static const String _uploadPreset = 'khniy6km';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      record = ModalRoute.of(context)?.settings.arguments
      as RecordModel?;
    }
  }

  Future<String?> _uploadToCloudinary(
      List<int> bytes, String fileName) async {
    try {
      final base64Data = base64Encode(bytes);
      final ext = fileName.split('.').last.toLowerCase();
      final mediaType = ext == 'pdf'
          ? 'application/pdf' : 'image/$ext';

      final url = Uri.parse(
          'https://api.cloudinary.com/v1_1/$_cloudName/auto/upload');

      final response = await http.post(url, body: {
        'file': 'data:$mediaType;base64,$base64Data',
        'upload_preset': _uploadPreset,
        'folder': 'shafy_medical',
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['secure_url'] as String?;
      }
      debugPrint('Cloudinary error: ${response.body}');
      return null;
    } catch (e) {
      debugPrint('Upload error: $e');
      return null;
    }
  }

  Future<void> _pickAndUpload({required bool isTest}) async {
    if (record == null) return;

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (file == null) return;

      setState(() => _uploading = true);

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(content: Text(l10n.thefilecouldnotberead)));
        }
        return;
      }

      final url = await _uploadToCloudinary(
          bytes, file.name);

      if (url != null) {
        final field = isTest
            ? 'testResultUrls' : 'scanResultUrls';

        await FirebaseFirestore.instance
            .collection('records')
            .doc(record!.id)
            .update({
          field: FieldValue.arrayUnion([url])
        });

        // Reload record
        final doc = await FirebaseFirestore.instance
            .collection('records')
            .doc(record!.id)
            .get();

        if (mounted && doc.exists) {
          setState(() {
            record = RecordModel.fromJson(
                doc.data()!, doc.id);
          });
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(isTest
                      ? l10n.theanalysisresulthasbeenuploaded
                      : l10n.xrayimageuploaded),
                  backgroundColor: Colors.green));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(
                  content: Text(l10n.theuploadfailedpleasetryagain),
                  backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      debugPrint('Pick/upload error: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _deleteFile(String url, bool isTest) async {
    if (record == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:  Text(l10n.deletefile),
        content:  Text(l10n.areyousureyouwanttodeletethisfile),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child:  Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:  Text(l10n.delete, style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      setState(() => _uploading = true);
      final field = isTest ? 'testResultUrls' : 'scanResultUrls';

      await FirebaseFirestore.instance
          .collection('records')
          .doc(record!.id)
          .update({
        field: FieldValue.arrayRemove([url])
      });

      // Reload record
      final doc = await FirebaseFirestore.instance
          .collection('records')
          .doc(record!.id)
          .get();

      if (mounted && doc.exists) {
        setState(() {
          record = RecordModel.fromJson(doc.data()!, doc.id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text(l10n.thefilewasdeleted), backgroundColor: Colors.green));
      }
    } catch (e) {
      debugPrint('Delete error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text(l10n.deletionfailed), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _openFile(String url) async {
    final isPdf = url.toLowerCase().contains('.pdf') || url.toLowerCase().contains('application');

    if (!isPdf) {
      // ━━━ Image Viewer ━━━
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => Stack(
          children: [
            InteractiveViewer(
              child: Container(
                color: Colors.black.withValues(alpha: 0.9),
                alignment: Alignment.center,
                child: Image.network(
                  url,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator(color: Colors.white));
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.broken_image_outlined,
                              color: Colors.white, size: 60),
                          AppSpacing.hMD,
                          Text(
                            l10n.theimagecouldnotbedisplayedThefilemaybecorruptedorunsupported,
                            style: AppTextStyles.bodyMDWhite,
                            textAlign: TextAlign.center,
                          ),
                          AppSpacing.hLG,
                          ElevatedButton.icon(
                            onPressed: () => _openInExternalBrowser(url),
                            icon: const Icon(Icons.open_in_browser),
                            label:  Text(l10n.openinexternalbrowser),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 40, right: 20,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
              ),
            ),
          ],
        ),
      );
      return;
    }

    // ━━━ PDF Handler ━━━
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Open PDF error: $e');
    }
  }

  Future<void> _openInExternalBrowser(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Open browser error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (record == null) {
      return Scaffold(
          appBar: AppBar(),
          body: Center(child: Text(l10n.nodataavailable)));
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: AppColors.greenColor,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: Column(
          children: [
            Text(l10n.prescription, style: AppTextStyles.h3White),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'طباعة الروشتة (Qorb Print)',
            icon: const Icon(Icons.print_outlined, color: Colors.white),
            onPressed: () {
              if (record != null) {
                PrescriptionPrintHelper.printPrescription(context, record!);
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.all(AppSizes.spaceLG),
            child: Column(
              children: [
                // Print Button Banner
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B5345),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                      ),
                    ),
                    onPressed: () {
                      if (record != null) {
                        PrescriptionPrintHelper.printPrescription(
                            context, record!);
                      }
                    },
                    icon: const Icon(Icons.print, size: 20),
                    label: const Text(
                      '🖨️ طباعة الروشتة وتصدير PDF (براند قُرب)',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
                AppSpacing.hMD,

                // ━━━ Family Banner ━━━
                if (record!.isFamilyMember)
                  _banner(
                      "هذه الوصفة لـ: ${record!.patientName}",
                      Colors.purple,
                      Icons.people_outline),

                // ━━━ Doctor ━━━
                _card(
                  color: AppColors.greenColor,
                  icon: Icons.medical_services_outlined,
                  title: l10n.doctor,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text("د. ${record!.doctorName}",
                          style: AppTextStyles.h4),
                      Text(record!.doctorSpecialization,
                          style: AppTextStyles.bodyGreen),
                      Text(
                          "${record!.date.day}/"
                              "${record!.date.month}/"
                              "${record!.date.year}",
                          style: AppTextStyles.bodySM),
                    ],
                  ),
                ),
                AppSpacing.hMD,

                // ━━━ Diagnosis ━━━
                _card(
                  color: AppColors.blueColor,
                  icon: Icons.description_outlined,
                  title: l10n.diagnosis,
                  child: Text(record!.diagnosis,
                      style: AppTextStyles.bodyMD),
                ),
                AppSpacing.hMD,

                // ━━━ Medicines ━━━
                if (record!.medicines.isNotEmpty) ...[
                  _card(
                    color: Colors.orange,
                    icon: Icons.medication_outlined,
                    title:
                    "الأدوية (${record!.medicines.length})",
                    child: Column(
                      children: record!.medicines.map((m) =>
                          Container(
                            margin: EdgeInsets.only(
                                bottom: AppSizes.spaceSM),
                            padding: EdgeInsets.all(
                                AppSizes.spaceMD),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(
                                  AppSizes.radiusSM),
                              border: Border.all(
                                  color: Colors.orange
                                      .withValues(alpha: 0.2)),
                            ),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(m['name'] ?? '',
                                    style: AppTextStyles.h4),
                                if ((m['dose'] ?? '').isNotEmpty)
                                  _row(l10n.dose, m['dose']!),
                                if ((m['timing'] ?? '').isNotEmpty)
                                  _row(l10n.howoften, m['timing']!),
                                if ((m['duration'] ?? '').isNotEmpty)
                                  _row(l10n.duration, m['duration']!),
                                if ((m['instructions'] ?? '').isNotEmpty)
                                  _row("تعليمات الدواء", m['instructions']!),
                                AppSpacing.hMD,
                                _MedicineAdherenceSection(
                                  patientId: record!.patientId,
                                  recordId: record!.id,
                                  medicineIndex: record!.medicines.indexOf(m),
                                  medicine: m,
                                  startDate: record!.date,
                                ),
                              ],
                            ),
                          )).toList(),
                    ),
                  ),
                  AppSpacing.hMD,
                ],

                // ━━━ Required Tests ━━━
                if (record!.requiredTests.isNotEmpty) ...[
                  _card(
                    color: Colors.orange,
                    icon: Icons.biotech_outlined,
                    title: l10n.requiredtests,
                    action: _uploading
                        ? SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2))
                        : IconButton(
                        onPressed: () =>
                            _pickAndUpload(isTest: true),
                        icon: Icon(
                            Icons.upload_file_outlined,
                            color: Colors.orange)),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSizes.spaceSM,
                          runSpacing: AppSizes.spaceXS,
                          children: record!.requiredTests
                              .map((t) => _chip(t,
                              Colors.orange)).toList(),
                        ),
                        AppSpacing.hMD,
                        if (record!.testResultUrls.isEmpty)
                          _uploadButton(
                              l10n.uploadtheanalysisresult,
                              Colors.orange,
                                  () => _pickAndUpload(isTest: true))
                        else ...[
                          Text(l10n.uploadedresults,
                              style: AppTextStyles.labelLG),
                          AppSpacing.hSM,
                          ...record!.testResultUrls.map((url) =>
                              _fileItem(url, true)),
                        ],
                      ],
                    ),
                  ),
                  AppSpacing.hMD,
                ],

                // ━━━ Required Scans ━━━
                if (record!.requiredScans.isNotEmpty) ...[
                  _card(
                    color: Colors.blue,
                    icon: Icons.image_search_outlined,
                    title: l10n.xraysrequired,
                    action: _uploading
                        ? SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2))
                        : IconButton(
                        onPressed: () =>
                            _pickAndUpload(isTest: false),
                        icon: Icon(
                            Icons.upload_file_outlined,
                            color: Colors.blue)),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSizes.spaceSM,
                          runSpacing: AppSizes.spaceXS,
                          children: record!.requiredScans
                              .map((s) => _chip(s,
                              Colors.blue)).toList(),
                        ),
                        AppSpacing.hMD,
                        if (record!.scanResultUrls.isEmpty)
                          _uploadButton(
                              l10n.uploadtheXrayimage,
                              Colors.blue,
                                  () => _pickAndUpload(isTest: false))
                        else ...[
                          Text(l10n.liftingrays,
                              style: AppTextStyles.labelLG),
                          AppSpacing.hSM,
                          ...record!.scanResultUrls.map((url) =>
                              _fileItem(url, false)),
                        ],
                      ],
                    ),
                  ),
                  AppSpacing.hMD,
                ],

                // ━━━ Wound Care ━━━
                if (record!.hasWoundCare) ...[
                  _card(
                    color: AppColors.greenColor,
                    icon: Icons.healing_outlined,
                    title: l10n.woundcareinstructions,
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.all(
                              AppSizes.spaceMD),
                          decoration: BoxDecoration(
                              color: AppColors.greenColor
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(
                                  AppSizes.radiusMD)),
                          child: Row(
                            children: [
                              Icon(Icons.schedule_outlined,
                                  color: AppColors.greenColor,
                                  size: AppSizes.iconSM),
                              AppSpacing.wSM,
                              Text(
                                  "تغيير الضمادة"
                                      '${record!.woundChangeDays == 1 ? 'يومياً (كل يوم)' : 'كل ${record!.woundChangeDays} أيام'}',
                                  style: AppTextStyles.h4.copyWith(
                                      color: AppColors.greenColor)),
                            ],
                          ),
                        ),
                        if (record!.woundCareInstructions
                            .isNotEmpty) ...[
                          AppSpacing.hMD,
                          Text(record!.woundCareInstructions,
                              style: AppTextStyles.bodyMD),
                        ],
                      ],
                    ),
                  ),
                  AppSpacing.hMD,
                ],

                // ━━━ Follow-up ━━━
                if (record!.hasFollowUp) ...[
                  _card(
                    color: AppColors.blueColor,
                    icon: Icons.event_repeat_outlined,
                    title: "موعد المراجعة 📅",
                    child: Container(
                      padding: EdgeInsets.all(AppSizes.spaceMD),
                      decoration: BoxDecoration(
                          color: AppColors.blueColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(
                              AppSizes.radiusMD)),
                      child: Row(
                        children: [
                          Icon(Icons.event_available_outlined,
                              color: AppColors.blueColor,
                              size: AppSizes.iconMD),
                          AppSpacing.wMD,
                          Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                  record!.followUpDate != null
                                      ? "${record!.followUpDate!.day}/${record!.followUpDate!.month}/${record!.followUpDate!.year}"
                                      : "بعد ${record!.followUpDays} أيام",
                                  style: AppTextStyles.h4.copyWith(
                                      color: AppColors.blueColor)),
                              Text("موعد المراجعة",
                                  style: AppTextStyles.bodySM),
                              if (record!.followUpNotes.isNotEmpty)
                                Text(record!.followUpNotes,
                                    style: AppTextStyles.bodySM),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppSpacing.hMD,
                ],

                // ━━━ Notes ━━━
                if (record!.notes.isNotEmpty) ...[
                  _card(
                    color: Colors.grey,
                    icon: Icons.notes_outlined,
                    title: "ملاحظات الطبيب",
                    child: Text(record!.notes,
                        style: AppTextStyles.bodyMD),
                  ),
                  AppSpacing.hMD,
                ],

                SizedBox(height: AppSizes.spaceXXL),
              ],
            ),
          ),

          // ← Loading overlay
          if (_uploading)
            Container(
              color: Colors.black26,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSizes.spaceXX),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        AppSpacing.hMD,
                        Text("جاري الرفع..."),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _banner(String text, Color color, IconData icon) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: AppSizes.spaceMD),
      padding: EdgeInsets.all(AppSizes.spaceMD),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
          border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Row(
        children: [
          Icon(icon, color: color, size: AppSizes.iconSM),
          AppSpacing.wSM,
          Text(text, style: AppTextStyles.bodyMD
              .copyWith(color: color)),
        ],
      ),
    );
  }

  Widget _card({
    required Color color,
    required IconData icon,
    required String title,
    required Widget child,
    Widget? action,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSizes.spaceLG),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
          border: Border(
              right: BorderSide(color: color, width: 4))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: color,
                      size: AppSizes.iconSM),
                  AppSpacing.wSM,
                  Text(title, style: AppTextStyles.h4
                      .copyWith(color: color)),
                ],
              ),
              action ?? const SizedBox.shrink(),
            ],
          ),
          AppSpacing.hMD,
          child,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.spaceXS),
      child: Row(
        children: [
          Text("$label: ", style: AppTextStyles.labelSM),
          Expanded(child: Text(value,
              style: AppTextStyles.bodySM
                  .copyWith(color: Colors.black87))),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppSizes.spaceSM,
          vertical: AppSizes.spaceXS),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppSizes.radiusXXL),
          border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Text(text, style: AppTextStyles.bodySM
          .copyWith(color: color)),
    );
  }

  Widget _uploadButton(
      String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: _uploading ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(AppSizes.spaceMD),
        decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.upload_file_outlined, color: color),
            AppSpacing.wSM,
            Text(label, style: AppTextStyles.bodyMD
                .copyWith(color: color)),
          ],
        ),
      ),
    );
  }

  Widget _fileItem(String url, bool isTest) {
    final isPdf = url.toLowerCase().contains('.pdf') ||
        url.toLowerCase().contains('application');
    final name = isPdf ? "PDF 📄" : "صورة 🖼️";

    return Container(
      margin: EdgeInsets.only(bottom: AppSizes.spaceSM),
      padding: EdgeInsets.all(AppSizes.spaceMD),
      decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(AppSizes.radiusMD),
          border: Border.all(color: Colors.grey.shade200)),
      child: Row(
        children: [
          Icon(
              isPdf
                  ? Icons.picture_as_pdf_outlined
                  : Icons.image_outlined,
              color: isPdf ? Colors.red : Colors.green,
              size: AppSizes.iconSM),
          AppSpacing.wSM,
          Expanded(child: Text(name,
              style: AppTextStyles.bodyMD)),
          IconButton(
            onPressed: () => _deleteFile(url, isTest),
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
          ),
          InkWell(
            onTap: () => _openFile(url),
            child: Row(
              children: [
                Icon(Icons.open_in_new,
                    color: AppColors.blueColor,
                    size: AppSizes.iconSM),
                AppSpacing.wXS,
                Text("افتح", style: AppTextStyles.bodyBlue),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicineAdherenceSection extends StatelessWidget {
  final String patientId;
  final String recordId;
  final int medicineIndex;
  final Map medicine;
  final DateTime startDate;

  const _MedicineAdherenceSection({
    required this.patientId,
    required this.recordId,
    required this.medicineIndex,
    required this.medicine,
    required this.startDate,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: MedicationAdherenceService.instance.getLog(
        patientId: patientId,
        recordId: recordId,
        medicineIndex: medicineIndex,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator(minHeight: 2);
        }

        final data = snapshot.data ?? {};
        final totalTaken = (data['totalTaken'] as num?)?.toInt() ?? 0;
        final timesPerDay = parseTimesPerDay(medicine);
        final durationDays = parseDurationDays(medicine['duration']?.toString());

        final expectedSoFar = expectedDosesSoFar(
          startDate: startDate,
          durationDays: durationDays,
          timesPerDay: timesPerDay,
        );

        final adherence = adherencePercent(
          totalTaken: totalTaken,
          expected: expectedSoFar,
        );

        final courseDay = courseDayNumber(startDate).clamp(1, durationDays);

        Color adherenceColor = Colors.red;
        if (adherence >= 80) {
          adherenceColor = Colors.green;
        } else if (adherence >= 50) {
          adherenceColor = Colors.orange;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text("مدى الالتزام:", style: AppTextStyles.labelSM),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: adherenceColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    "التزام $adherence%",
                    style: AppTextStyles.bodySM.copyWith(
                      color: adherenceColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.hXS,
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: expectedSoFar > 0 ? (totalTaken / expectedSoFar).clamp(0.0, 1.0) : 0,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(adherenceColor),
                minHeight: 4,
              ),
            ),
            AppSpacing.hXS,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "جرعة $totalTaken من $expectedSoFar متوقعة",
                  style: AppTextStyles.bodySM.copyWith(color: Colors.grey),
                ),
                Text(
                  "اليوم $courseDay من $durationDays",
                  style: AppTextStyles.bodySM.copyWith(color: Colors.grey),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
