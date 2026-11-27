// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_analytics/firebase_analytics.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:shafy/Screens/HomeScreens/Patient_Home/medical_record_details/medical_record_details_screen.dart';
// import '../../features/view_model/record_model.dart';
// import '../../utils/Colors.dart';
// import '../../utils/app_sizes.dart';
// import '../../utils/app_text_styles.dart';
// import '../../utils/app_spacing.dart';
// import 'package:shafy/widget/empty_state_widget.dart';
//
// class SharedPrescriptionsScreen extends StatefulWidget {
//   static const String route = "SharedPrescriptionsScreen";
//   const SharedPrescriptionsScreen({super.key});
//
//   @override
//   State<SharedPrescriptionsScreen> createState() =>
//       _SharedPrescriptionsScreenState();
// }
//
// class _SharedPrescriptionsScreenState
//     extends State<SharedPrescriptionsScreen> {
//   @override
//   void initState() {
//     super.initState();
//     FirebaseAnalytics.instance.logScreenView(
//       screenName: 'SharedPrescriptionsScreen',
//       screenClass: 'SharedPrescriptionsScreen',
//     );
//   }
//
//   final String doctorId =
//       FirebaseAuth.instance.currentUser!.uid;
//   late final Stream<QuerySnapshot> _stream = FirebaseFirestore
//       .instance
//       .collection('shared_prescriptions')
//       .where('toDoctorId', isEqualTo: doctorId)
//       .orderBy('sharedAt', descending: true)
//       .limit(30)
//       .snapshots();
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade100,
//       appBar: AppBar(
//         backgroundColor: AppColors.blueColor,
//         iconTheme: IconThemeData(color: Colors.white),
//         centerTitle: true,
//         title: Column(
//           children: [
//             Text("Shared Prescriptions",
//                 style: AppTextStyles.h3White),
//             Text("روشتات مشاركة معك",
//                 style: AppTextStyles.bodyMDWhite),
//           ],
//         ),
//       ),
//       body: StreamBuilder<QuerySnapshot>(
//         stream: _stream,
//         builder: (context, snapshot) {
//           if (snapshot.connectionState ==
//               ConnectionState.waiting) {
//             return Center(child: CircularProgressIndicator());
//           }
//
//           final docs = snapshot.data?.docs ?? [];
//
//           if (docs.isEmpty) {
//             return const EmptyStateWidget(
//               icon: Icons.share_outlined,
//               title: "لا توجد روشتات مشاركة حالياً",
//               message: "عندما يقوم أي مريض بمشاركة روشتته معك، ستظهر تفاصيلها هنا تلقائياً.",
//             );
//           }
//
//           return ListView.builder(
//             padding: EdgeInsets.all(AppSizes.spaceLG),
//             itemCount: docs.length,
//             itemBuilder: (_, i) {
//               final shared = docs[i].data()
//               as Map<String, dynamic>;
//               final sharedId = docs[i].id;
//               final recordId = shared['recordId'] ?? '';
//               final status = shared['status'] ?? 'pending';
//               final sharedAt =
//               (shared['sharedAt'] as Timestamp).toDate();
//               final patientName =
//                   shared['patientName'] ?? 'مريض';
//
//               return FutureBuilder<DocumentSnapshot>(
//                 future: FirebaseFirestore.instance
//                     .collection('records')
//                     .doc(recordId)
//                     .get(),
//                 builder: (context, snap) {
//                   if (snap.connectionState ==
//                       ConnectionState.waiting) {
//                     return Container(
//                         height: 80,
//                         margin: EdgeInsets.only(
//                             bottom: AppSizes.spaceMD),
//                         decoration: BoxDecoration(
//                             color: Colors.white,
//                             borderRadius: BorderRadius.circular(
//                                 AppSizes.radiusMD)),
//                         child: Center(
//                             child: CircularProgressIndicator(
//                                 strokeWidth: 2)));
//                   }
//
//                   final data = snap.data?.data()
//                   as Map<String, dynamic>?;
//                   if (data == null) return SizedBox();
//
//                   final record = RecordModel.fromJson(
//                       data, recordId);
//
//                   return GestureDetector(
//                     onTap: () async {
//                       if (status == 'pending') {
//                         await FirebaseFirestore.instance
//                             .collection('shared_prescriptions')
//                             .doc(sharedId)
//                             .update({'status': 'seen'});
//                       }
//                       if (context.mounted) {
//                         Navigator.pushNamed(
//                             context,
//                             MedicalRecordDetailsScreen.route,
//                             arguments: record);
//                       }
//                     },
//                     child: Container(
//                       margin: EdgeInsets.only(
//                           bottom: AppSizes.spaceMD),
//                       padding: EdgeInsets.all(AppSizes.spaceLG),
//                       decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(
//                               AppSizes.radiusMD),
//                           border: status == 'pending'
//                               ? Border.all(
//                               color: Colors.purple,
//                               width: 2)
//                               : null),
//                       child: Column(
//                         crossAxisAlignment:
//                         CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             mainAxisAlignment:
//                             MainAxisAlignment.spaceBetween,
//                             children: [
//                               Row(
//                                 children: [
//                                   Icon(Icons.person_outline,
//                                       color: AppColors.blueColor,
//                                       size: AppSizes.iconSM),
//                                   AppSpacing.wSM,
//                                   Text(patientName,
//                                       style: AppTextStyles.h4),
//                                 ],
//                               ),
//                               if (status == 'pending')
//                                 Container(
//                                     padding: EdgeInsets.symmetric(
//                                         horizontal: AppSizes.spaceSM,
//                                         vertical: AppSizes.spaceXS),
//                                     decoration: BoxDecoration(
//                                         color: Colors.purple.shade50,
//                                         borderRadius:
//                                         BorderRadius.circular(
//                                             AppSizes.radiusXXL)),
//                                     child: Text("جديد 🆕",
//                                         style: AppTextStyles.bodySM
//                                             .copyWith(
//                                             color: Colors.purple,
//                                             fontWeight:
//                                             FontWeight.bold))),
//                             ],
//                           ),
//                           AppSpacing.hSM,
//                           Text(
//                               "التشخيص: ${record.diagnosis}",
//                               style: AppTextStyles.bodyMD,
//                               maxLines: 2,
//                               overflow: TextOverflow.ellipsis),
//                           AppSpacing.hXS,
//                           Row(
//                             children: [
//                               Icon(Icons.medication_outlined,
//                                   size: AppSizes.iconSM,
//                                   color: Colors.grey),
//                               AppSpacing.wXS,
//                               Text(
//                                   "${record.medicines.length} أدوية",
//                                   style: AppTextStyles.bodySM),
//                               AppSpacing.wMD,
//                               Icon(
//                                   Icons.calendar_today_outlined,
//                                   size: AppSizes.iconSM,
//                                   color: Colors.grey),
//                               AppSpacing.wXS,
//                               Text(
//                                   "${sharedAt.day}/"
//                                       "${sharedAt.month}/"
//                                       "${sharedAt.year}",
//                                   style: AppTextStyles.bodySM),
//                             ],
//                           ),
//                           AppSpacing.hSM,
//                           Container(
//                             padding: EdgeInsets.all(
//                                 AppSizes.spaceSM),
//                             decoration: BoxDecoration(
//                                 color: Colors.orange.shade50,
//                                 borderRadius:
//                                 BorderRadius.circular(
//                                     AppSizes.radiusSM),
//                                 border: Border.all(
//                                     color: Colors.orange.shade200)),
//                             child: Row(
//                               children: [
//                                 Icon(Icons.warning_amber,
//                                     size: AppSizes.iconSM,
//                                     color: Colors.orange),
//                                 AppSpacing.wXS,
//                                 Expanded(
//                                     child: Text(
//                                         "راجع الأدوية قبل الوصف",
//                                         style: AppTextStyles.bodySM
//                                             .copyWith(
//                                             color: Colors.orange))),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   );
//                 },
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }