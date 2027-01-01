import 'package:flutter/material.dart';

import '../../../../shared/widgets/app_network_image.dart';

/// Galeria horizontal de fotos do perfil (RF10).
class PhotoGallery extends StatelessWidget {
  const PhotoGallery({required this.photos, super.key});

  final List<String> photos;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AppNetworkImage(url: photos[i], width: 200, height: 120),
        ),
      ),
    );
  }
}
