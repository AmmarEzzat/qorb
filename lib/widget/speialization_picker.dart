// lib/widget/specialization_picker.dart

import 'package:flutter/material.dart';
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
              top: Radius.circular(24))),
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
              margin: EdgeInsets.only(top: 12),
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          SizedBox(height: 12),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("اختر التخصص الطبي",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    )),
                SizedBox(height: 12),
                TextField(
                  controller: searchController,
                  onChanged: _filter,
                  decoration: InputDecoration(
                    hintText: "ابحث عن تخصص...",
                    prefixIcon: Icon(Icons.search),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          _filter('');
                        })
                        : null,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    contentPadding: EdgeInsets.symmetric(
                        vertical: 10),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 8),
          Divider(height: 1),

          Expanded(
            child: filtered.isEmpty
                ? Center(
                child: Text("لا توجد نتائج",
                    style: TextStyle(color: Colors.grey)))
                : ListView.builder(
              controller: sc,
              padding: EdgeInsets.symmetric(
                  horizontal: 16, vertical: 8),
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
                        fontSize: 14,
                        color: isSelected
                            ? AppColors.blueColor
                            : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      )),
                  trailing: isSelected
                      ? Icon(Icons.check_circle,
                      color: AppColors.blueColor)
                      : null,
                  tileColor: isSelected
                      ? AppColors.blueColor.withOpacity(0.05)
                      : null,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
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