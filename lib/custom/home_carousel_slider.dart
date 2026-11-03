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

class HomeCarouselSlider extends StatefulWidget {
  final HomePresenter? homeData;
  final BuildContext? context;
  const HomeCarouselSlider({super.key, this.homeData, this.context});

  @override
  State<HomeCarouselSlider> createState() => _HomeCarouselSliderState();
}

class _HomeCarouselSliderState extends State<HomeCarouselSlider> {
  PageController? _controller;
  Timer? _timer;

  void _initIfNeeded(int itemCount) {
    if (_controller != null || itemCount == 0) return;
    _controller = PageController(initialPage: itemCount * 5000);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_controller!.hasClients) {
        _controller!.nextPage(
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeInExpo,
        );
      }
    });
  }

  void _onSlideTap(BuildContext context, String? rawUrl) {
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
    // Do nothing (instead of showing a router error) for unknown routes.
    if (router.configuration.findMatch(Uri.parse(target)).isError) return;
    router.go(target);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeData = widget.homeData!;

    if (homeData.isCarouselInitial && homeData.carouselImageList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: ShimmerHelper().buildBasicShimmer(height: 120),
      );
    } else if (homeData.carouselImageList.isNotEmpty) {
      final items = homeData.carouselImageList;
      _initIfNeeded(items.length);
      if (_controller == null) return Container(height: 100);

      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 30,
              spreadRadius: 0.5,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: AspectRatio(
          aspectRatio: 338 / 140,
          child: PageView.builder(
            controller: _controller!,
            itemCount: items.length * 10000,
            itemBuilder: (context, index) {
              final i = items[index % items.length];
              final bool hasUrl = i.url != null && i.url!.trim().isNotEmpty;
              return SizedBox(
                width: double.infinity,
                child: hasUrl
                    ? InkWell(
                        onTap: () => _onSlideTap(context, i.url),
                        child: AIZImage.radiusImage(i.photo, 0),
                      )
                    : AIZImage.radiusImage(i.photo, 0),
              );
            },
          ),
        ),
      );
    } else if (!homeData.isCarouselInitial && homeData.carouselImageList.isEmpty) {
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
