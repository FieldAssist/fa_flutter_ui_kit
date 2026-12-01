import 'dart:async';

import 'package:fa_flutter_core/fa_flutter_core.dart';
import 'package:flutter/material.dart';

import 'network_svg_icon_bloc.dart';

/// The SVG icon at [url]. Shows [placeholder] while it loads, and
/// [errorWidget] (or [placeholder]) when it cannot be drawn. Use it instead of
/// `SvgPicture.network`; [NetworkSvgIconBloc] says why.
class NetworkSvgIcon extends _SvgIcon {
  const NetworkSvgIcon({
    required this.url,
    required super.placeholder,
    required super.fit,
    super.errorWidget,
    super.width,
    super.height,
    super.colorFilter,
    super.key,
  });

  final String url;

  @override
  String get _source => url;

  @override
  Future<void> _load(NetworkSvgIconBloc bloc) => bloc.load(url);
}

/// The SVG icon in the local file at [path]. Shows [placeholder] while it
/// loads, and [errorWidget] (or [placeholder]) when it cannot be drawn: a
/// missing file, or one that is not an SVG. Use it instead of
/// `SvgPicture.file`; [NetworkSvgIconBloc] says why.
class FileSvgIcon extends _SvgIcon {
  const FileSvgIcon({
    required this.path,
    required super.placeholder,
    required super.fit,
    super.errorWidget,
    super.width,
    super.height,
    super.colorFilter,
    super.key,
  });

  final String path;

  @override
  String get _source => path;

  @override
  Future<void> _load(NetworkSvgIconBloc bloc) => bloc.loadFile(path);
}

abstract class _SvgIcon extends StatefulWidget {
  const _SvgIcon({
    required this.placeholder,
    required this.fit,
    this.errorWidget,
    this.width,
    this.height,
    this.colorFilter,
    super.key,
  });

  final Widget placeholder;

  /// Shown when the icon cannot be loaded or drawn; [placeholder] if null.
  final Widget? errorWidget;
  final double? width;
  final double? height;
  final BoxFit fit;
  final ColorFilter? colorFilter;

  /// Where the icon comes from; a new one loads it again.
  String get _source;

  Future<void> _load(NetworkSvgIconBloc bloc);

  @override
  State<_SvgIcon> createState() => _SvgIconState();
}

class _SvgIconState extends State<_SvgIcon> {
  late NetworkSvgIconBloc _bloc;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_SvgIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._source != widget._source) {
      _bloc.dispose();
      _load();
    }
  }

  void _load() {
    _bloc = NetworkSvgIconBloc();
    unawaited(widget._load(_bloc));
  }

  @override
  void dispose() {
    _bloc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      // A new source starts over from its own icon, not the old one.
      key: ValueKey(widget._source),
      initialData: _bloc.svgStream.valueOrNull,
      stream: _bloc.svgStream,
      builder: (context, snapshot) {
        // No result yet: still loading.
        if (!_bloc.svgStream.hasValue) {
          return widget.placeholder;
        }
        final svg = snapshot.data;
        if (svg == null) {
          return widget.errorWidget ?? widget.placeholder;
        }
        return SvgPicture.string(
          svg,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          colorFilter: widget.colorFilter,
          placeholderBuilder: (_) => widget.placeholder,
        );
      },
    );
  }
}
