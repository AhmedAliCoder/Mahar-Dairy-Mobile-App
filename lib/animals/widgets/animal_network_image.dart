import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';
import 'package:mahar_dairy_farm/utils/local_storage/token_storage.dart';

class AnimalNetworkImage extends StatefulWidget {
  const AnimalNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.errorBuilder,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;

  @override
  State<AnimalNetworkImage> createState() => _AnimalNetworkImageState();
}

class _AnimalNetworkImageState extends State<AnimalNetworkImage> {
  late Future<Map<String, String>?> _headers;

  @override
  void initState() {
    super.initState();
    _headers = _loadHeaders();
  }

  Future<Map<String, String>?> _loadHeaders() async {
    final imageUri = Uri.tryParse(widget.url);
    final apiUri = Uri.tryParse(APIConstants.baseUrl);
    if (imageUri == null ||
        apiUri == null ||
        imageUri.origin != apiUri.origin) {
      return null;
    }

    final token = await TokenStorage.read();
    if (token == null || token.isEmpty) return null;
    return {'Authorization': 'Bearer $token'};
  }

  @override
  void didUpdateWidget(covariant AnimalNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _headers = _loadHeaders();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, String>?>(
    future: _headers,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return widget.errorBuilder?.call(
              context,
              snapshot.error!,
              snapshot.stackTrace,
            ) ??
            const Icon(Icons.broken_image_outlined);
      }
      if (!snapshot.hasData &&
          snapshot.connectionState != ConnectionState.done) {
        return const Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      }
      return Image.network(
        widget.url,
        headers: snapshot.data,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        errorBuilder:
            widget.errorBuilder ??
            (_, __, ___) => const Icon(Icons.broken_image_outlined),
      );
    },
  );
}
