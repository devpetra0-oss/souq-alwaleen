import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class MyImage {
  static Widget imageNetworkPlaceholder({
    String? url,
    double height = 0.0,
    double elevation = 0.0,
    double width = 0.0,
    BorderRadiusGeometry radius = BorderRadius.zero,
    BoxFit fit = BoxFit.cover,
    Color backgroundColor = Colors.white,
  }) {
    return Material(
      color: backgroundColor,
      elevation: elevation,
      borderRadius: radius,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(borderRadius: radius),
        child: url != null && url.isNotEmpty
            ? ClipRRect(
                borderRadius: radius,
                child: CachedNetworkImage(
                  imageUrl: url,
                  height: height,
                  width: width,
                  fit: fit,
                  placeholder: (_, __) => Image.asset(
                    'assets/placeholder.png',
                    height: height,
                    width: width,
                    fit: BoxFit.cover,
                  ),
                  errorWidget: (_, __, ___) => Image.asset(
                    'assets/placeholder.png',
                    height: height,
                    width: width,
                    fit: BoxFit.cover,
                  ),
                ),
              )
            : Image.asset(
                'assets/placeholder.png',
                height: height,
                width: width,
                fit: BoxFit.cover,
              ),
      ),
    );
  }
}
