import 'dart:async';

import 'package:flutter/widgets.dart';

import 'ads_service.dart';
import 'app_ads.dart';

/// A banner ad for the bottom of the screen. In an app with a main
/// navigation, the layout shows one on every destination, between the
/// screen and its bar. Elsewhere, put `const AppBannerAd()` at the bottom of
/// a screen where a banner belongs, never on a screen without content of the
/// app, such as a sign-in.
///
/// It shows a banner of the provider of the ads only while `appAds.showsAds`
/// holds, as wide as the room that it has without the insets of the device
/// at its sides, and keeps itself above the inset at the bottom. While a
/// banner loads, it keeps the room of the banner, so that the screen above
/// it does not move under the finger of the user when the banner comes.
/// Without a banner, such as when no ad fills it, while the consent
/// framework does not allow ads, or while the app is ad-free, it takes no
/// room.
class AppBannerAd extends StatefulWidget {
  /// Creates the banner.
  const AppBannerAd({super.key});

  @override
  State<AppBannerAd> createState() => _AppBannerAdState();
}

class _AppBannerAdState extends State<AppBannerAd> {
  /// The width for which a banner loads or loaded, if any.
  int? _width;

  /// The height that the banner takes while it loads, if the provider told
  /// it.
  double? _reserved;

  /// The banner that shows, once it loaded.
  AdsBanner? _banner;

  /// Counts the loads, so that a load that a later one replaced drops what
  /// it gets.
  int _loads = 0;

  @override
  void initState() {
    super.initState();
    appAds.showsAds.addListener(_follow);
  }

  @override
  void dispose() {
    appAds.showsAds.removeListener(_follow);
    _loads++;
    _banner?.dispose();
    super.dispose();
  }

  /// Follows whether the app shows ads: a banner loads once it does, and
  /// goes once it stops.
  void _follow() {
    if (!appAds.showsAds.value) {
      _loads++;
      final banner = _banner;
      _banner = null;
      _reserved = null;
      _width = null;
      banner?.dispose();
    }
    setState(() {});
  }

  /// Loads a banner for [width], and keeps its room while it loads.
  Future<void> _load(int width) async {
    final load = ++_loads;
    final height = await appAds.bannerHeight(width);
    if (!mounted || load != _loads) return;
    if (_banner == null && height != null && height > 0) {
      setState(() => _reserved = height);
    }
    final banner = await appAds.loadBanner(width);
    if (!mounted || load != _loads) {
      banner?.dispose();
      return;
    }
    final replaced = _banner;
    setState(() {
      _banner = banner;
      _reserved = null;
    });
    replaced?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!appAds.showsAds.value) return const SizedBox.shrink();
    final insets = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - insets.left - insets.right).truncate();
        if (width > 0 && width != _width) {
          _width = width;
          // After the frame, since a load changes the state of the widget.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _width == width) unawaited(_load(width));
          });
        }
        final banner = _banner;
        final Widget shown;
        if (banner != null) {
          // As high as the banner, wherever the screen puts the widget.
          shown = Center(
            heightFactor: 1,
            child: SizedBox(
              width: banner.size.width,
              height: banner.size.height,
              child: banner.build(context),
            ),
          );
        } else if (_reserved case final height?) {
          shown = SizedBox(height: height);
        } else {
          return const SizedBox.shrink();
        }
        return SafeArea(top: false, child: shown);
      },
    );
  }
}
