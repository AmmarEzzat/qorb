// lib/widget/rating_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shafy/features/rating/rating_cupit.dart';



class RatingWidget extends StatelessWidget {
  final String doctorId;
  final bool interactive; // للمريض يقيم
  const RatingWidget({
    super.key,
    required this.doctorId,
    this.interactive = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RatingCubit, RatingState>(
      builder: (context, state) {
        double rating = 0;
        int count = 0;
        double? myRating;

        if (state is RatingLoaded) {
          rating = state.rating;
          count = state.count;
          myRating = state.myRating;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // عرض التقييم
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                    count > 0
                        ? rating.toStringAsFixed(1)
                        : "لا يوجد تقييم",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    )),
                SizedBox(width: 4),
                ...List.generate(5, (i) => Icon(
                  i < rating.round()
                      ? Icons.star
                      : Icons.star_border,
                  color: Colors.amber,
                  size: 16,
                )),
                SizedBox(width: 4),
                if (count > 0)
                  Text("($count)",
                      style: TextStyle(
                          color: Colors.grey, fontSize: 12)),
              ],
            ),

            // زرار التقييم للمريض
            if (interactive) ...[
              SizedBox(height: 8),
              GestureDetector(
                onTap: () => _showRatingDialog(
                    context, doctorId, myRating),
                child: Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 16),
                      SizedBox(width: 4),
                      Text(
                          myRating != null
                              ? "تقييمك: ${myRating.toStringAsFixed(1)}"
                              : "قيّم الدكتور",
                          style: TextStyle(
                            color: Colors.amber,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  void _showRatingDialog(BuildContext context,
      String doctorId, double? currentRating) {
    double selectedRating = currentRating ?? 0;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text("تقييم الطبيب",
              textAlign: TextAlign.right),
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
                          setState(() => selectedRating = i + 1.0),
                      child: Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          i < selectedRating
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                          size: 36,
                        ),
                      ),
                    )),
              ),
              SizedBox(height: 8),
              Text(
                  selectedRating == 0 ? ""
                      : selectedRating == 1 ? "سيء جداً 😞"
                      : selectedRating == 2 ? "سيء 😕"
                      : selectedRating == 3 ? "متوسط 😐"
                      : selectedRating == 4 ? "جيد 😊"
                      : "ممتاز 🌟",
                  style: TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                  )),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("إلغاء")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber),
              onPressed: selectedRating == 0
                  ? null
                  : () {
                context.read<RatingCubit>().rateDoctor(
                  doctorId: doctorId,
                  rating: selectedRating,
                );
                Navigator.pop(context);
              },
              child: Text("إرسال التقييم",
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}