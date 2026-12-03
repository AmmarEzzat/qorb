// lib/widget/review_widget.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../utils/Colors.dart';
import '../utils/app_sizes.dart';
import '../utils/app_text_styles.dart';
import '../utils/app_spacing.dart';

class ReviewWidget extends StatefulWidget {
  final String doctorId;
  final bool canReview;

  const ReviewWidget({
    super.key,
    required this.doctorId,
    this.canReview = false,
  });

  @override
  State<ReviewWidget> createState() => _ReviewWidgetState();
}

class _ReviewWidgetState extends State<ReviewWidget> {
  late Stream<QuerySnapshot> _reviewsStream;

  @override
  void initState() {
    super.initState();
    _reviewsStream = FirebaseFirestore.instance
        .collection('reviews')
        .where('doctorId', isEqualTo: widget.doctorId)
        .orderBy('date', descending: true)
        .limit(10)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("آراء المرضى 💬",
                style: AppTextStyles.h4),
            if (widget.canReview)
              GestureDetector(
                onTap: () => _showReviewDialog(context),
                child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.spaceMD,
                        vertical: AppSizes.spaceXS),
                    decoration: BoxDecoration(
                        color: AppColors.greenColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(
                            AppSizes.radiusXXL),
                        border: Border.all(
                            color: AppColors.greenColor
                                .withValues(alpha: 0.3))),
                    child: Text("+ أضف تقييم",
                        style: AppTextStyles.bodyGreen)),
              ),
          ],
        ),
        AppSpacing.hMD,

        StreamBuilder<QuerySnapshot>(
          stream: _reviewsStream,
          builder: (context, snap) {
            if (snap.hasError) {
              return Container(
                padding: EdgeInsets.all(AppSizes.spaceLG),
                child: Center(
                  child: Text(
                    "حدث خطأ أثناء تحميل التقييمات. قد يتطلب الأمر إعداد فهارس Firestore.",
                    style: AppTextStyles.bodyGrey,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final docs = snap.data?.docs ?? [];

            if (docs.isEmpty) {
              return Container(
                  padding: EdgeInsets.all(AppSizes.spaceLG),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(
                          AppSizes.radiusMD)),
                  child: Center(
                      child: Text("لا يوجد تقييمات بعد",
                          style: AppTextStyles.bodyGrey)));
            }

            return Column(
              children: docs.map((doc) {
                final r = doc.data() as Map<String, dynamic>;
                final date =
                (r['date'] as Timestamp).toDate();
                final rating = (r['rating'] ?? 0).toDouble();

                return Container(
                  margin: EdgeInsets.only(
                      bottom: AppSizes.spaceMD),
                  padding: EdgeInsets.all(AppSizes.spaceLG),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(
                          AppSizes.radiusMD)),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                  radius: AppSizes.avatarSM / 2,
                                  backgroundColor: AppColors
                                      .greenColor.withValues(alpha: 0.1),
                                  child: Text(
                                      (r['patientName'] ?? 'م')[0]
                                          .toUpperCase(),
                                      style: AppTextStyles.bodyGreen)),
                              AppSpacing.wSM,
                              Text(r['patientName'] ?? 'مريض',
                                  style: AppTextStyles.labelLG),
                            ],
                          ),
                          Row(
                            children: [
                              ...List.generate(5, (i) => Icon(
                                  i < rating.round()
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: Colors.amber,
                                  size: AppSizes.iconSM)),
                            ],
                          ),
                        ],
                      ),
                      AppSpacing.hSM,
                      Text(r['review'] ?? '',
                          style: AppTextStyles.bodyMD),
                      AppSpacing.hXS,
                      Text(
                          "${date.day}/${date.month}/${date.year}",
                          style: AppTextStyles.bodySM),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  void _showReviewDialog(BuildContext context) {
    final reviewController = TextEditingController();
    double rating = 5;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text("شاركنا تجربتك",
              textAlign: TextAlign.center),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Stars
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) =>
                      GestureDetector(
                          onTap: () =>
                              setState(() => rating = i + 1.0),
                          child: Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                  i < rating
                                      ? Icons.star : Icons.star_border,
                                  color: Colors.amber,
                                  size: 36)))),
                ),

                Text(
                    rating == 1 ? "سيء جداً 😞"
                        : rating == 2 ? "سيء 😕"
                        : rating == 3 ? "متوسط 😐"
                        : rating == 4 ? "جيد 😊"
                        : "ممتاز 🌟",
                    style: TextStyle(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold)),

                AppSpacing.hLG,

                TextField(
                  controller: reviewController,
                  maxLines: 4,
                  maxLength: 300,
                  decoration: InputDecoration(
                      hintText:
                      "اكتب تجربتك مع الدكتور...",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                              AppSizes.radiusMD))),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("إلغاء")),
            ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.greenColor),
                onPressed: () async {
                  if (reviewController.text.trim().isEmpty) return;
                  final uid =
                      FirebaseAuth.instance.currentUser!.uid;
                  final userDoc = await FirebaseFirestore.instance
                      .collection('users').doc(uid).get();

                  await FirebaseFirestore.instance
                      .collection('reviews')
                      .doc('${widget.doctorId}_$uid')
                      .set({
                    'doctorId': widget.doctorId,
                    'patientId': uid,
                    'patientName':
                    userDoc.data()?['name'] ?? 'مريض',
                    'rating': rating,
                    'review': reviewController.text.trim(),
                    'date': Timestamp.now(),
                  });

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text("✅ شكراً على مشاركتك"),
                            backgroundColor: Colors.green));
                  }
                },
                child: Text("نشر التقييم",
                    style: TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }
}