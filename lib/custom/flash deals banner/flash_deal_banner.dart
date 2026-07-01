import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/aiz_image.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/home_presenter.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

class FlashDealBanner extends StatefulWidget {
  final HomePresenter? homeData;
  final BuildContext? context;

  const FlashDealBanner({super.key, this.homeData, this.context});

  @override
  State<FlashDealBanner> createState() => _FlashDealBannerState();
}

class _FlashDealBannerState extends State<FlashDealBanner> {
  PageController? _controller;
  Timer? _timer;

  void _initIfNeeded(int itemCount) {
    if (_controller != null || itemCount == 0) return;
    _controller = PageController(
      viewportFraction: 0.60,
      initialPage: itemCount * 5000,
    );
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_controller!.hasClients) {
        _controller!.nextPage(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildItem(BuildContext context, dynamic banner) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 0, top: 0, bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: const Color(0xff000000).withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () {
              final url = banner.url?.split(AppConfig.DOMAIN_PATH).last;
              if (url != null && url.isNotEmpty) {
                GoRouter.of(context).go(url);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid URL')),
                );
              }
            },
            child: AIZImage.radiusImage(banner.photo, 6),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final homeData = widget.homeData;

    if (homeData == null) {
      return const SizedBox(
        height: 100,
        child: Center(child: Text('No data available')),
      );
    }

    if (homeData.isFlashDealInitial && homeData.flashDealBannerImageList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(
          left: 18.0,
          right: 18,
          top: 10,
          bottom: 20,
        ),
        child: ShimmerHelper().buildBasicShimmer(height: 120),
      );
    } else if (homeData.flashDealBannerImageList.isNotEmpty) {
      final items = homeData.flashDealBannerImageList;
      _initIfNeeded(items.length);
      if (_controller == null) return Container(height: 100);

      return SizedBox(
        height: 237,
        child: PageView.builder(
          controller: _controller!,
          itemCount: items.length * 10000,
          itemBuilder: (context, index) =>
              _buildItem(context, items[index % items.length]),
        ),
      );
    } else if (!homeData.isFlashDealInitial &&
        homeData.flashDealBannerImageList.isEmpty) {
      return SizedBox(
        height: 100,
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.no_carousel_image_found,
            style: TextStyle(color: MyTheme.font_grey),
          ),
        ),
      );
    } else {
      return Container(height: 100);
    }
  }
}
