

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';




class RatingWidget extends StatefulWidget {
  final String doctorId;
  final bool interactive;
  final double? initialRating;
  final int? initialCount;

  const RatingWidget({
    super.key,
    required this.doctorId,
    this.interactive = false,
    this.initialRating,
    this.initialCount,
  });

  @override
  State<RatingWidget> createState() => _RatingWidgetState();
}

class _RatingWidgetState extends State<RatingWidget> {
  double rating = 0;
  int count = 0;
  double? myRating;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialRating != null) {
      rating = widget.initialRating!;
      count = widget.initialCount ?? 0;
      isLoading = false;
      if (widget.interactive) {
        _loadMyRating();
      }
    } else {
      _loadRating();
    }
  }

  Future<void> _loadMyRating() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final myDoc = await FirebaseFirestore.instance
          .collection('ratings')
          .doc('${widget.doctorId}_$uid')
          .get();
      if (myDoc.exists && mounted) {
        setState(() {
          myRating = (myDoc.data()?['rating'] ?? 0).toDouble();
        });
      }
    } catch (_) {}
  }

  Future<void> _loadRating() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;

      // جيب تقييم الدكتور
      final doctorDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.doctorId)
          .get();

      final r = (doctorDoc.data()?['rating'] ?? 0.0).toDouble();
      final c = doctorDoc.data()?['ratingCount'] ?? 0;

      // جيب تقييمي
      double? mine;
      if (uid != null) {
        final myDoc = await FirebaseFirestore.instance
            .collection('ratings')
            .doc('${widget.doctorId}_$uid')
            .get();
        if (myDoc.exists) {
          mine = (myDoc.data()?['rating'] ?? 0).toDouble();
        }
      }

      if (mounted) {
        setState(() {
          rating = r;
          count = c;
          myRating = mine;
          isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _submitRating(double newRating) async {
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final ratingDocId = '${widget.doctorId}_$uid';

      final oldDoc = await FirebaseFirestore.instance
          .collection('ratings')
          .doc(ratingDocId)
          .get();

      // حفظ التقييم
      await FirebaseFirestore.instance
          .collection('ratings')
          .doc(ratingDocId)
          .set({
        'doctorId': widget.doctorId,
        'patientId': uid,
        'rating': newRating,
        'createdAt': Timestamp.now(),
      });

      // تحديث الـ average
      final doctorDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.doctorId)
          .get();

      final currentRating =
      (doctorDoc.data()?['rating'] ?? 0.0).toDouble();
      final currentCount =
          doctorDoc.data()?['ratingCount'] ?? 0;

      double newAvg;
      int newCount;

      if (oldDoc.exists) {
        final oldRating =
        (oldDoc.data()?['rating'] ?? 0).toDouble();
        final total =
            (currentRating * currentCount) - oldRating + newRating;
        newCount = currentCount;
        newAvg = total / newCount;
      } else {
        final total =
            (currentRating * currentCount) + newRating;
        newCount = currentCount + 1;
        newAvg = total / newCount;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.doctorId)
          .update({
        'rating': double.parse(newAvg.toStringAsFixed(1)),
        'ratingCount': newCount,
      });

      setState(() {
        myRating = newRating;
        rating = double.parse(newAvg.toStringAsFixed(1));
        count = newCount;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text("✅ تم إرسال تقييمك"),
                backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text("حدث خطأ، حاول مرة أخرى"),
                backgroundColor: Colors.red));
      }
    }
  }

  void _showRatingDialog() {
    double selected = myRating ?? 0;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text("تقييم الطبيب",
              textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("كيف كانت تجربتك؟",
                  style: TextStyle(color: Colors.grey)),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) =>
                    GestureDetector(
                      onTap: () =>
                          setState(() => selected = i + 1.0),
                      child: Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          i < selected
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                          size: 38,
                        ),
                      ),
                    )),
              ),
              SizedBox(height: 8),
              Text(
                  selected == 0 ? ""
                      : selected == 1 ? "سيء جداً 😞"
                      : selected == 2 ? "سيء 😕"
                      : selected == 3 ? "متوسط 😐"
                      : selected == 4 ? "جيد 😊"
                      : "ممتاز 🌟",
                  style: TextStyle(
                    color: Colors.amber,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  )),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("إلغاء",
                    style: TextStyle(color: Colors.grey))),
            ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber),
                onPressed: selected == 0 ? null : () {
                  Navigator.pop(context);
                  _submitRating(selected);
                },
                child: Text("إرسال",
                    style: TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Stars Display
        Row(
          children: [
            ...List.generate(5, (i) => Icon(
                i < rating.round()
                    ? Icons.star : Icons.star_border,
                color: Colors.amber, size: AppSizes.iconSM)),
            AppSpacing.wXS,
            Flexible(
              child: Text(
                  count > 0
                      ? "${rating.toStringAsFixed(1)} ($count تقييم)"
                      : "لا يوجد تقييمات",
                  style: TextStyle(
                      color: Colors.grey, fontSize: AppSizes.sm),
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),

        // Rate Button
        if (widget.interactive) ...[
          AppSpacing.hSM,
          GestureDetector(
            onTap: _showRatingDialog,
            child: Container(
              padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceMD, vertical: AppSizes.spaceXS),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppSizes.radiusSM),
                border: Border.all(
                    color: Colors.amber.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_outline,
                      color: Colors.amber, size: AppSizes.iconSM),
                  AppSpacing.wXS,
                  Text(
                      myRating != null
                          ? "تقييمك: ${myRating!.toStringAsFixed(0)} ⭐"
                          : "قيّم الطبيب",
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: AppSizes.sm,
                        fontWeight: FontWeight.bold,
                      )),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}