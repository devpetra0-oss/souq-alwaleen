import 'dart:async';

import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_config.dart';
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

  void _onBannerTap(BuildContext context, String? rawUrl) {
    final String url = rawUrl?.trim() ?? '';
    if (url.isEmpty) return;

    final Uri? uri = Uri.tryParse(url);
    if (uri == null) return;

    final bool isExternal =
        uri.hasAuthority && !uri.host.endsWith(AppConfig.DOMAIN_PATH);
    if (isExternal) {
      launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    final String path = url.split(AppConfig.DOMAIN_PATH).last;
    if (path.isEmpty) return;
    // Drop a trailing slash (e.g. "/categories/") so it matches the route.
    final Uri parsed = Uri.parse(path);
    final String cleanPath =
        parsed.path.length > 1 && parsed.path.endsWith('/')
            ? parsed.path.substring(0, parsed.path.length - 1)
            : parsed.path;
    final String target = parsed.replace(path: cleanPath).toString();
    final router = GoRouter.of(context);
    // Do nothing for paths that are not in the router table.
    if (router.configuration.findMatch(Uri.parse(target)).isError) return;
    router.go(target);
  }

  Widget _buildItem(BuildContext context, dynamic bannerItem) {
    final String? bannerUrl = bannerItem.url;
    final bool hasUrl = bannerUrl != null && bannerUrl.trim().isNotEmpty;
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
            onTap: hasUrl ? () => _onBannerTap(context, bannerItem.url) : null,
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
