import 'package:flutter/material.dart';

class OnceStreamBuilder<T> extends StatefulWidget {
  const OnceStreamBuilder({
    super.key,
    required this.createStream,
    required this.builder,
    this.identity,
    this.initialData,
  });

  final Stream<T> Function() createStream;
  final AsyncWidgetBuilder<T> builder;
  final Object? identity;
  final T? initialData;

  @override
  State<OnceStreamBuilder<T>> createState() => _OnceStreamBuilderState<T>();
}

class _OnceStreamBuilderState<T> extends State<OnceStreamBuilder<T>> {
  late Stream<T> _stream;
  Object? _identity;

  @override
  void initState() {
    super.initState();
    _identity = widget.identity;
    _stream = widget.createStream();
  }

  @override
  void didUpdateWidget(OnceStreamBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.identity != _identity) {
      _identity = widget.identity;
      _stream = widget.createStream();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<T>(
      stream: _stream,
      initialData: widget.initialData,
      builder: widget.builder,
    );
  }
}
