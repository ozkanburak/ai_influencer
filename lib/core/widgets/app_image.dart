import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';

bool isRemoteImagePath(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
}

ImageProvider<Object> appImageProvider(String value) {
  if (isRemoteImagePath(value)) {
    return CachedNetworkImageProvider(value);
  }
  return FileImage(File(value));
}

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
  });

  final String path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) {
      return errorWidget ?? const SizedBox.shrink();
    }

    if (isRemoteImagePath(path)) {
      return CachedNetworkImage(
        imageUrl: path,
        fit: fit,
        width: width,
        height: height,
        placeholder: (context, url) =>
            placeholder ?? const CupertinoActivityIndicator(),
        errorWidget: (context, url, error) =>
            errorWidget ??
            const Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              color: CupertinoColors.systemGrey,
            ),
      );
    }

    return Image.file(
      File(path),
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (context, error, stackTrace) =>
          errorWidget ??
          const Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
            color: CupertinoColors.systemGrey,
          ),
    );
  }
}
