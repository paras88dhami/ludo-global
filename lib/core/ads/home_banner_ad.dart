import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../theme/ludo_global_tokens.dart';
import 'ad_diagnostics.dart';
import 'ad_ids.dart';
import 'ad_service.dart';
import 'banner_request_gate.dart';

class HomeBannerAd extends StatefulWidget {
  const HomeBannerAd({super.key});

  @override
  State<HomeBannerAd> createState() => _HomeBannerAdState();
}

class _HomeBannerAdState extends State<HomeBannerAd> {
  static const _retryDelay = Duration(seconds: 60);
  static const _loadDeadline = Duration(seconds: 30);
  final BannerRequestGate _gate = BannerRequestGate();
  BannerAd? _bannerAd;
  BannerAd? _pendingAd;
  Timer? _retryTimer;
  Timer? _loadTimer;
  int _availableWidth = 0;

  @override
  void initState() {
    super.initState();
    AdService.instance.addListener(_onConsentChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final width = (
      MediaQuery.sizeOf(context).width - (LudoGlobalSpacing.md * 2)
    ).floor();
    if (width != _availableWidth) {
      _invalidate();
      _availableWidth = width;
    }
    _tryLoadBanner();
  }

  void _onConsentChanged() {
    if (!mounted) {
      return;
    }
    if (!AdService.instance.canShowAds) {
      _invalidate();
    } else {
      _tryLoadBanner();
    }
    setState(() {});
  }

  Future<void> _disposeSafely(Ad ad) async {
    try {
      await ad.dispose();
    } catch (error) {
      AdDiagnostics.event('banner dispose failed: ${error.runtimeType}');
    }
  }

  void _invalidate() {
    _gate.reset();
    _retryTimer?.cancel();
    _retryTimer = null;
    _loadTimer?.cancel();
    _loadTimer = null;
    final pending = _pendingAd;
    final loaded = _bannerAd;
    _pendingAd = null;
    _bannerAd = null;
    if (pending != null) {
      unawaited(_disposeSafely(pending));
    }
    if (loaded != null) {
      unawaited(_disposeSafely(loaded));
    }
  }

  bool _isCurrent(int generation) {
    return mounted && _gate.isPending(generation);
  }

  void _tryLoadBanner() {
    if (!mounted ||
        _retryTimer != null ||
        _availableWidth <= 0 ||
        !AdService.instance.canShowAds) {
      return;
    }
    final generation = _gate.begin();
    if (generation == null) {
      return;
    }
    _loadTimer = Timer(_loadDeadline, () {
      _fail(generation, 'deadline exceeded');
    });
    unawaited(_loadBanner(_availableWidth, generation));
  }

  void _fail(int generation, String reason) {
    if (!_isCurrent(generation) || !_gate.fail(generation)) {
      return;
    }
    _loadTimer?.cancel();
    _loadTimer = null;
    final pending = _pendingAd;
    _pendingAd = null;
    if (pending != null) {
      unawaited(_disposeSafely(pending));
    }
    AdDiagnostics.event('banner load failed: $reason');

    // At most one delayed retry per banner generation cycle. Never request
    // while in the background or without fresh UMP permission.
    if (_gate.canBegin && AdService.instance.canShowAds) {
      _retryTimer = Timer(_retryDelay, () {
        _retryTimer = null;
        if (!mounted ||
            WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
            ModalRoute.of(context)?.isCurrent == false) {
          return;
        }
        _tryLoadBanner();
      });
    }
  }

  Future<void> _loadBanner(int width, int generation) async {
    try {
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width)
          .timeout(const Duration(seconds: 5));
      if (!_isCurrent(generation)) {
        return;
      }
      if (size == null || !AdService.instance.canShowAds) {
        _fail(generation, 'size or consent unavailable');
        return;
      }

      final allowed = await ConsentInformation.instance.canRequestAds()
          .timeout(const Duration(seconds: 3), onTimeout: () => false);
      if (!_isCurrent(generation)) {
        return;
      }
      if (!allowed || !AdService.instance.canShowAds) {
        _fail(generation, 'consent not available');
        return;
      }

      final ad = BannerAd(
        adUnitId: AdIds.banner,
        request: const AdRequest(),
        size: size,
        listener: BannerAdListener(
          onAdLoaded: (Ad loadedAd) {
            if (!_isCurrent(generation)) {
              // Invalidation or timeout already disposed the owned ad.
              return;
            }
            if (!AdService.instance.canShowAds) {
              _fail(generation, 'consent changed before load completed');
              return;
            }
            if (!_gate.succeed(generation)) {
              return;
            }
            _loadTimer?.cancel();
            _loadTimer = null;
            _pendingAd = null;
            AdDiagnostics.event('banner loaded');
            setState(() {
              _bannerAd = loadedAd as BannerAd;
            });
          },
          onAdFailedToLoad: (Ad failedAd, LoadAdError error) {
            _fail(generation, '${error.domain}/${error.code}');
          },
        ),
      );
      _pendingAd = ad;
      await ad.load();
    } catch (error) {
      _fail(generation, error.runtimeType.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final BannerAd? ad = _bannerAd;
    if (!AdService.instance.canShowAds || ad == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 54),
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(LudoGlobalRadius.small),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }

  @override
  void dispose() {
    AdService.instance.removeListener(_onConsentChanged);
    _invalidate();
    super.dispose();
  }
}
