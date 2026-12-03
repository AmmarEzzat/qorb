import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shafy/utils/app_sizes.dart';

class GenericSearchField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final IconData prefixIcon;
  final Future<List<Map<String, dynamic>>> Function(String query) searchCallback;
  final Widget Function(Map<String, dynamic> item) itemBuilder;
  final Function(Map<String, dynamic> item)? onItemSelected;

  const GenericSearchField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.hintText,
    required this.prefixIcon,
    required this.searchCallback,
    required this.itemBuilder,
    this.onItemSelected,
  });

  @override
  State<GenericSearchField> createState() => _GenericSearchFieldState();
}

class _GenericSearchFieldState extends State<GenericSearchField> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  List<Map<String, dynamic>> _suggestions = [];
  Timer? _debounce;
  bool _isLoading = false;

  void _onChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    if (query.isEmpty) {
      _hideOverlay();
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 300), () async {
      setState(() => _isLoading = true);
      final results = await widget.searchCallback(query);
      
      if (mounted) {
        setState(() {
          _suggestions = results;
          _isLoading = false;
        });
        _showOverlay();
      }
    });
  }

  void _showOverlay() {
    _hideOverlay();
    if (_suggestions.isEmpty) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: size.width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, size.height + 5),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
            color: Colors.white,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 250),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusMD),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: _suggestions.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = _suggestions[index];
                  return InkWell(
                    onTap: () {
                      if (widget.onItemSelected != null) {
                        widget.onItemSelected!(item);
                      } else {
                        // Default behavior if no onItemSelected is provided
                        widget.controller.text = item['name'] ?? item['name_en'] ?? '';
                      }
                      _hideOverlay();
                      FocusScope.of(context).unfocus();
                    },
                    child: widget.itemBuilder(item),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _hideOverlay();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: TextFormField(
        controller: widget.controller,
        onChanged: _onChanged,
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          prefixIcon: Icon(widget.prefixIcon, color: Colors.blue),
          suffixIcon: _isLoading 
            ? const SizedBox(width: 20, height: 20, child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
            : widget.controller.text.isNotEmpty 
              ? IconButton(icon: const Icon(Icons.clear, size: 20), onPressed: () {
                  widget.controller.clear();
                  _hideOverlay();
                })
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMD)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMD),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
      ),
    );
  }
}
