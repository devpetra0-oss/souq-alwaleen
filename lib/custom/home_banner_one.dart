import 'dart:async';

import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';

import '../helpers/shimmer_helper.dart';
import '../my_theme.dart';
import '../presenter/home_presenter.dart';
import 'aiz_image.dart';

class HomeBannerOne extends StatefulWidget {
  final HomePresenter? homeData;
  final BuildContext? context;

  const HomeBannerOne({super.key, this.homeData, this.context});

  @override
  State<HomeBannerOne> createState() => _HomeBannerOneState();
}

class _HomeBannerOneState extends State<HomeBannerOne> {
  PageController? _controller;
  Timer? _timer;

  void _initIfNeeded(int itemCount) {
    if (_controller != null || itemCount == 0) return;
    _controller = PageController(
      viewportFraction: 0.43,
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

  Widget _buildItem(BuildContext context, dynamic bannerItem) {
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
              final String? fullUrl = bannerItem.url;
              if (fullUrl == null || fullUrl.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No link available')),
                );
                return;
              }
              try {
                final Uri uri = Uri.parse(fullUrl);
                if (uri.pathSegments.isNotEmpty) {
                  final String slug = uri.pathSegments.last;
                  if (uri.path.contains('/category/')) {
                    GoRouter.of(context).push('/category/$slug');
                  } else if (uri.path.contains('/product/')) {
                    GoRouter.of(context).push('/product/$slug');
                  } else if (uri.path.contains('/brand/')) {
                    GoRouter.of(context).push('/brand/$slug');
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Unknown link type')),
                    );
                  }
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Invalid link: $e')),
                );
              }
            },
            child: AIZImage.radiusImage(bannerItem.photo, 6),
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

    if (homeData.isBannerOneInitial && homeData.bannerOneImageList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(
          left: 18.0,
          right: 18,
          top: 10,
          bottom: 20,
        ),
        child: ShimmerHelper().buildBasicShimmer(height: 120),
      );
    } else if (homeData.bannerOneImageList.isNotEmpty) {
      final items = homeData.bannerOneImageList;
      _initIfNeeded(items.length);
      if (_controller == null) return Container(height: 100);

      return SizedBox(
        height: 166,
        child: PageView.builder(
          controller: _controller!,
          // Unbounded count: a huge finite itemCount makes the fixed-extent
          // sliver's max scroll extent lose precision and trip an assertion.
          itemBuilder: (context, index) =>
              _buildItem(context, items[index % items.length]),
        ),
      );
    } else if (!homeData.isBannerOneInitial &&
        homeData.bannerOneImageList.isEmpty) {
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
