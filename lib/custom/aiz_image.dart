import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AIZImage {
  static Widget basicImage(
    String url, {
    BoxFit fit = BoxFit.cover,
    int? memCacheWidth,
    int? memCacheHeight,
  }) {
    return CachedNetworkImage(
      fit: fit,
      imageUrl: url,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      progressIndicatorBuilder: (context, string, progress) {
        return Image.asset(
          "assets/placeholder_rectangle.png",
          fit: BoxFit.cover,
        );
      },
      errorWidget: (context, url, error) => Image.asset(
        "assets/placeholder_rectangle.png",
        fit: BoxFit.cover,
      ),
    );
  }

  static Widget radiusImage(
    String? url,
    double radius, {
    BoxFit fit = BoxFit.cover,
    bool isShadow = true,
    int? memCacheWidth,
    int? memCacheHeight,
  }) {
    return Container(
      decoration: BoxDecoration(
          image: DecorationImage(
              image: CachedNetworkImageProvider(
                url ?? "",
                maxWidth: memCacheWidth,
                maxHeight: memCacheHeight,
              ),
              fit: fit,
              onError: (obj, e) {
                //  return AssetImage("assets/placeholder_rectangle.png");
              }),
          borderRadius: BorderRadius.circular(radius),
          color: Colors.white,
          boxShadow: isShadow
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(.08),
                    blurRadius: 20,
                    spreadRadius: 0.0,
                    offset: Offset(0.0, 10.0), // shadow direction: bottom right
                  )
                ]
              : []),
    );
  }
}
