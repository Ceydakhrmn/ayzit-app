// =============================================
// widgets/ad_banner.dart
// Bottom anchored adaptive banner. Takes no space (height 0) until an ad
// has loaded, and shows nothing for Ayzit Pro users, when the load fails
// or when ads are unavailable. The ad is disposed with the widget.
//
// Never place this on the calendar, cycle logging or symptom screens.
// =============================================

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/ads/ad_ids.dart';
import '../services/ad_service.dart';

class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    AdService.instance.changes.addListener(_sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    if (AdService.instance.userIsPremium.value == true) {
      _drop();
      return;
    }
    if (_requested || !AdService.instance.canShowAds) return;
    _requested = true;
    _load();
  }

  Future<void> _load() async {
    final unitId = AdIds.banner(
      isAndroid: Platform.isAndroid,
      isRelease: kReleaseMode,
    );
    if (unitId == null) return;
    final width = MediaQuery.sizeOf(context).width.truncate();
    // Current replacement for the deprecated
    // getCurrentOrientationAnchoredAdaptiveBannerAdSize.
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null) return;

    final ad = BannerAd(
      adUnitId: unitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('AdBanner failed: ${error.message}');
          ad.dispose();
          if (mounted) {
            setState(() {
              _ad = null;
              _loaded = false;
            });
          }
        },
      ),
    );
    setState(() => _ad = ad);
    await ad.load();
  }

  void _drop() {
    final ad = _ad;
    if (ad == null) return;
    ad.dispose();
    setState(() {
      _ad = null;
      _loaded = false;
    });
  }

  @override
  void dispose() {
    AdService.instance.changes.removeListener(_sync);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
