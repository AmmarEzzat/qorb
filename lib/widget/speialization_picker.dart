// lib/widget/specialization_picker.dart

import 'package:flutter/material.dart';
import 'package:shafy/utils/app_spacing.dart';
import 'package:shafy/utils/app_sizes.dart';
import '../utils/Colors.dart';
import '../utils/specializations.dart';

class SpecializationPicker extends StatefulWidget {
  final String? selectedValue;
  final Function(String) onSelected;

  const SpecializationPicker({
    super.key,
    this.selectedValue,
    required this.onSelected,
  });

  static void show(
      BuildContext context,
      String? current,
      Function(String) onSelected,
      ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusXXL))),
      builder: (_) => SpecializationPicker(
        selectedValue: current,
        onSelected: (val) {
          onSelected(val);
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  State<SpecializationPicker> createState() =>
      _SpecializationPickerState();
}

class _SpecializationPickerState
    extends State<SpecializationPicker> {
  final searchController = TextEditingController();
  // ← List<String> مباشرة
  List<String> filtered = AppSpecializations.all;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _filter(String q) {
    setState(() {
      filtered = q.isEmpty
          ? AppSpecializations.all
          : AppSpecializations.all
          .where((s) => s.toLowerCase()
          .contains(q.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      expand: false,
      builder: (_, sc) => Column(
        children: [
          Center(
            child: Container(
              margin: EdgeInsets.only(top: AppSizes.spaceMD),
              width: AppSizes.avatarMD, height: AppSizes.spaceXS,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
            ),
          ),
          AppSpacing.hMD,

          Padding(
            padding: AppSpacing.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("اختر التخصص الطبي",
                    style: TextStyle(
                      fontSize: AppSizes.xl,
                      fontWeight: FontWeight.bold,
                    )),
                AppSpacing.hMD,
                TextField(
                  controller: searchController,
                  onChanged: _filter,
                  decoration: InputDecoration(
                    hintText: "ابحث عن تخصص...",
                    prefixIcon: Icon(Icons.search, size: AppSizes.iconMD),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                        icon: Icon(Icons.clear, size: AppSizes.iconMD),
                        onPressed: () {
                          searchController.clear();
                          _filter('');
                        })
                        : null,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
                    contentPadding: EdgeInsets.symmetric(
                        vertical: 10),
                  ),
                ),
              ],
            ),
          ),

          AppSpacing.hSM,
          Divider(height: 1),

          Expanded(
            child: filtered.isEmpty
                ? Center(
                child: Text("لا توجد نتائج",
                    style: TextStyle(color: Colors.grey, fontSize: AppSizes.md)))
                : ListView.builder(
              controller: sc,
              padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceLG, vertical: AppSizes.spaceSM),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                // ← spec هنا String مباشرة
                final String spec = filtered[i];
                final isSelected =
                    spec == widget.selectedValue;

                return ListTile(
                  title: Text(
                      spec, // ← String مباشرة
                      style: TextStyle(
                        fontSize: AppSizes.md,
                        color: isSelected
                            ? AppColors.blueColor
                            : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      )),
                  trailing: isSelected
                      ? Icon(Icons.check_circle,
                      color: AppColors.blueColor, size: AppSizes.iconSM)
                      : null,
                  tileColor: isSelected
                      ? AppColors.blueColor.withOpacity(0.05)
                      : null,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusSM)),
                  onTap: () => widget.onSelected(spec),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}