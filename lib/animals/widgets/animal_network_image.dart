import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mahar_dairy_farm/utils/constants/api_constants.dart';
import 'package:mahar_dairy_farm/utils/local_storage/token_storage.dart';
import 'package:mahar_dairy_farm/utils/offline/offline_store.dart';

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
  static const _maximumCachedImageBytes = 256 * 1024;
  late Future<Uint8List?> _imageBytes;

  @override
  void initState() {
    super.initState();
    _imageBytes = _loadImageBytes();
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

  String get _cacheKey =>
      'animal-image-${base64Url.encode(utf8.encode(widget.url))}';

  Future<Uint8List?> _loadCachedImage() async {
    try {
      final cached = await OfflineStore.read(_cacheKey);
      if (cached is String) return base64Decode(cached);
    } catch (error) {
      if (kDebugMode) debugPrint('Could not read cached animal image: $error');
    }
    return null;
  }

  Future<Uint8List?> _loadImageBytes() async {
    if (widget.url.isEmpty) return null;
    final cached = await _loadCachedImage();
    if (cached != null) return cached;
    try {
      final headers = await _loadHeaders();
      final response = await http
          .get(Uri.parse(widget.url), headers: headers)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        return cached;
      }

      final bytes = response.bodyBytes;
      if (bytes.length <= _maximumCachedImageBytes) {
        try {
          await OfflineStore.write(_cacheKey, base64Encode(bytes));
        } catch (error) {
          if (kDebugMode) {
            debugPrint('Could not cache animal image: $error');
          }
        }
      }
      return bytes;
    } on TimeoutException {
      return cached;
    } on http.ClientException {
      return cached;
    } catch (error) {
      if (kDebugMode) debugPrint('Could not load animal image: $error');
      return cached;
    }
  }

  @override
  void didUpdateWidget(covariant AnimalNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _imageBytes = _loadImageBytes();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _imageBytes,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return Image.memory(
          snapshot.data!,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          gaplessPlayback: true,
          errorBuilder:
              widget.errorBuilder ??
              (_, __, ___) => const Icon(Icons.broken_image_outlined),
        );
      }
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
        return const Icon(Icons.image_outlined);
      }
      return widget.errorBuilder?.call(
            context,
            StateError('Image is not available locally.'),
            null,
          ) ??
          const Icon(Icons.broken_image_outlined);
    },
  );
}
