import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_diagnostics.dart';
import 'ad_free_match_credits.dart';
import 'ad_ids.dart';
import 'full_screen_ad_session.dart';

enum RewardedAdOutcome {
  earned,
  unavailable,
  dismissedWithoutReward,
}

class AdService extends ChangeNotifier with WidgetsBindingObserver {
  AdService._();

  static final AdService instance = AdService._();

  static const String _adFreeMatchesKey = 'ad_free_matches';

  SharedPreferences? _preferences;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  bool _initialized = false;
  bool _initializing = false;
  bool _observingLifecycle = false;
  bool _sdkStarting = false;
  int _sdkFailures = 0;
  Timer? _sdkRetryTimer;
  Stopwatch? _interstitialFailure;
  Stopwatch? _rewardedFailure;
  static const _loadCooldown = Duration(seconds: 60);
  bool _canRequestAds = false;
  int _consentGeneration = 0;
  bool _privacyOptionsRequired = false;
  bool _interstitialLoading = false;
  bool _rewardedLoading = false;
  final AdFreeMatchCredits _credits = AdFreeMatchCredits();
  bool _fullscreenBusy = false;

  bool get isInitialized => _initialized;
  bool get canShowAds => _initialized && _canRequestAds;
  bool get privacyOptionsRequired => _privacyOptionsRequired;
  int get adFreeMatches => _credits.count;

  Future<void> initialize() async {
    if (_initializing || _initialized) {
      return;
    }

    _initializing = true;
    if (!_observingLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      _observingLifecycle = true;
    }

    try {
      _preferences = await SharedPreferences.getInstance();
      _credits.restore(
        _preferences?.getInt(_adFreeMatchesKey) ?? 0,
        (value) async {
          await _preferences?.setInt(_adFreeMatchesKey, value);
        },
      );

      // Google recommends updating UMP consent information on each launch.
      final bool updated = await _requestConsentInfoUpdate();
      if (kDebugMode) {
        await _logConsentStatus('After consent update');
      }
      if (updated) {
        await _showConsentFormIfRequired();
      }

      // On network errors, UMP can still allow ads from saved consent.
      await _refreshConsentState();

      if (_canRequestAds) {
        await _startAds();
      }
    } catch (error) {
      AdDiagnostics.event('startup failed: ${error.runtimeType}');
      // The game remains playable without advertising.
      await _refreshConsentState();
      if (_canRequestAds) {
        await _startAds();
      }
    } finally {
      _initializing = false;
    }
  }

  void _logConsent(String message) {
    if (kDebugMode) {
      debugPrint('[UMP] $message');
    }
  }

  Future<void> _logConsentStatus(String stage) async {
    if (!kDebugMode) {
      return;
    }

    try {
      final ConsentStatus status =
          await ConsentInformation.instance.getConsentStatus();
      final bool formAvailable =
          await ConsentInformation.instance.isConsentFormAvailable();
      _logConsent('$stage: status=$status, formAvailable=$formAvailable');
    } catch (error) {
      _logConsent('$stage: diagnostic query failed: $error');
    }
  }

  ConsentRequestParameters _consentRequestParameters() {
    const String testDeviceId =
        String.fromEnvironment('LUDO_UMP_TEST_DEVICE_ID');

    // Debug-only geography simulation; release builds always use real geography.
    if (kDebugMode && testDeviceId.isNotEmpty) {
      _logConsent('EEA debug geography enabled');
      return ConsentRequestParameters(
        consentDebugSettings: ConsentDebugSettings(
          debugGeography: DebugGeography.debugGeographyEea,
          testIdentifiers: [testDeviceId],
        ),
      );
    }
    _logConsent('Using real device geography');
    return ConsentRequestParameters();
  }

  Future<bool> _requestConsentInfoUpdate() async {
    final Completer<bool> result = Completer<bool>();

    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        _consentRequestParameters(),
        () {
          _logConsent('Consent information update succeeded');
          if (!result.isCompleted) {
            result.complete(true);
          }
        },
        (FormError error) {
          AdDiagnostics.event('consent update failed: ${error.errorCode}');
          _logConsent('Consent update failed: ${error.errorCode}: ${error.message}');
          if (!result.isCompleted) {
            result.complete(false);
          }
        },
      );

      return await result.future;
    } catch (error) {
      AdDiagnostics.event('consent update exception: ${error.runtimeType}');
      _logConsent('Consent update exception: $error');
      return false;
    }
  }

  Future<void> _showConsentFormIfRequired() async {
    final Completer<void> dismissed = Completer<void>();

    try {
      await ConsentForm.loadAndShowConsentFormIfRequired(
        (FormError? error) {
          if (error != null) {
            AdDiagnostics.event('consent form failed: ${error.errorCode}');
            _logConsent('Consent form failed: ${error.errorCode}: ${error.message}');
          } else {
            _logConsent('Consent form callback completed without error');
          }
          if (!dismissed.isCompleted) {
            dismissed.complete();
          }
        },
      );
      await dismissed.future;
    } catch (error) {
      AdDiagnostics.event('consent form exception: ${error.runtimeType}');
      _logConsent('Consent form exception: $error');
      // If the form fails, canRequestAds() decides whether ads are allowed.
    }
  }

  Future<void> _refreshConsentState() async {
    bool allowed = false;
    bool optionsRequired = false;

    try {
      allowed = await ConsentInformation.instance.canRequestAds();
      optionsRequired =
          await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (error) {
      AdDiagnostics.event('consent permission failed: ${error.runtimeType}');
      _logConsent('Consent permission query failed: $error');
      // Fail closed when the SDK cannot confirm permission.
      allowed = false;
    }

    _canRequestAds = allowed;
    _privacyOptionsRequired = optionsRequired;
    AdDiagnostics.event('canRequestAds=$allowed');
    _logConsent('canRequestAds=$allowed, privacyOptionsRequired=$optionsRequired');
    if (kDebugMode) {
      await _logConsentStatus('Current consent');
    }

    if (!allowed) {
      _consentGeneration++;
      _interstitialLoading = false;
      _rewardedLoading = false;
      final InterstitialAd? interstitial = _interstitialAd;
      final RewardedAd? rewarded = _rewardedAd;

      _interstitialAd = null;
      _rewardedAd = null;

      if (interstitial != null) {
        unawaited(_disposeAd(interstitial));
      }
      if (rewarded != null) {
        unawaited(_disposeAd(rewarded));
      }
    }

    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_initialized &&
        !_initializing &&
        _sdkFailures == 1 &&
        _sdkRetryTimer == null) {
      unawaited(_startAds());
    }
  }

  void _scheduleSdkRetry() {
    if (_sdkFailures != 1 || _sdkRetryTimer != null) {
      return;
    }
    _sdkRetryTimer = Timer(const Duration(seconds: 30), () {
      _sdkRetryTimer = null;
      if (_isForeground) {
        unawaited(_startAds());
      }
    });
  }

  Future<void> _startAds() async {
    if (!_canRequestAds || _sdkStarting || _sdkRetryTimer != null) {
      return;
    }

    if (!_initialized) {
      if (_sdkFailures >= 2) {
        return;
      }
      _sdkStarting = true;
      try {
        // Recovery must not bypass UMP or issue a second concurrent init.
        if (_sdkFailures > 0) {
          final allowed = await ConsentInformation.instance.canRequestAds()
              .timeout(const Duration(seconds: 3), onTimeout: () => false);
          if (!allowed || !_canRequestAds || !_isForeground) {
            AdDiagnostics.event('SDK recovery deferred: consent or lifecycle');
            return;
          }
        }
        await MobileAds.instance.initialize();
        _initialized = true;
        AdDiagnostics.event('SDK initialized');
      } catch (error) {
        _sdkFailures++;
        AdDiagnostics.event('SDK initialization failed: ${error.runtimeType}');
        _scheduleSdkRetry();
        return;
      } finally {
        _sdkStarting = false;
      }
    }

    notifyListeners();
    unawaited(_loadInterstitial());
    unawaited(_loadRewarded());
  }

  Future<bool> showPrivacyOptionsForm() async {
    if (!_privacyOptionsRequired) {
      return false;
    }

    final Completer<FormError?> dismissed = Completer<FormError?>();

    try {
      await ConsentForm.showPrivacyOptionsForm((FormError? error) {
        if (!dismissed.isCompleted) {
          dismissed.complete(error);
        }
      });

      final FormError? error = await dismissed.future;
      if (error != null) {
        AdDiagnostics.event('privacy options failed: ${error.errorCode}');
        _logConsent('Privacy options failed: ${error.errorCode}: ${error.message}');
      } else {
        _logConsent('Privacy options callback completed without error');
      }
      await _refreshConsentState();

      if (_canRequestAds) {
        await _startAds();
      }

      return error == null;
    } catch (error) {
      AdDiagnostics.event('privacy options exception: ${error.runtimeType}');
      await _refreshConsentState();
      return false;
    }
  }

  Future<bool> _mayRequestAds() async {
    if (!canShowAds) {
      return false;
    }

    final generation = _consentGeneration;
    try {
      final allowed = await ConsentInformation.instance.canRequestAds().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          AdDiagnostics.event('consent permission timed out');
          return false;
        },
      );
      return allowed && canShowAds && generation == _consentGeneration;
    } catch (error) {
      AdDiagnostics.event('consent request failed: ${error.runtimeType}');
      return false;
    }
  }

  bool get _isForeground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  bool _claimFullscreen() {
    if (_fullscreenBusy || !_isForeground) {
      return false;
    }
    _fullscreenBusy = true;
    return true;
  }

  Future<void> _disposeAd(Ad ad) async {
    try {
      await ad.dispose();
    } catch (_) {
      // SDK cleanup must never block the game.
    }
  }

  Future<RewardedAdOutcome> showRewardedForAdFreeMatch() async {
    if (!_claimFullscreen()) {
      return RewardedAdOutcome.unavailable;
    }

    FullScreenAdSession? activeSession;
    try {
      if (!await _mayRequestAds() || !_isForeground) {
        return RewardedAdOutcome.unavailable;
      }

      final RewardedAd? ad = _rewardedAd;
      if (ad == null) {
        unawaited(_loadRewarded());
        return RewardedAdOutcome.unavailable;
      }
      _rewardedAd = null;

      final session = FullScreenAdSession(foreground: _isForeground);
      activeSession = session;
      final lifecycle = AppLifecycleListener(
        onStateChange: (state) =>
            session.updateForeground(state == AppLifecycleState.resumed),
      );
      bool rewardEarned = false;
      RewardedAdOutcome outcome = RewardedAdOutcome.unavailable;

      bool uiReturned = false;

      void complete(RewardedAdOutcome result) {
        if (!session.finish()) {
          return;
        }
        outcome = result;
        if (uiReturned) {
          _fullscreenBusy = false;
        }
        unawaited(_disposeAd(ad));
        unawaited(_loadRewarded());
      }

      ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
        onAdShowedFullScreenContent: (_) => session.markShown(),
        onAdDismissedFullScreenContent: (_) {
          complete(rewardEarned
              ? RewardedAdOutcome.earned
              : RewardedAdOutcome.dismissedWithoutReward);
        },
        onAdFailedToShowFullScreenContent: (_, error) {
          if (!session.isTerminal) {
            _rewardedFailure = Stopwatch()..start();
          }
          AdDiagnostics.event(
            'rewarded show failed: ${error.domain}/${error.code}',
          );
          complete(RewardedAdOutcome.unavailable);
        },
      );

      Future<void> launch() async {
        try {
          await ad.show(onUserEarnedReward: (_, __) {
            if (rewardEarned || session.isTerminal) {
              return;
            }
            rewardEarned = true;
            // The SDK reward callback, not a timeout, earns exactly one credit.
            unawaited(_credits.grant());
          });
        } catch (error) {
          if (!session.isTerminal) {
            _rewardedFailure = Stopwatch()..start();
          }
          AdDiagnostics.event('rewarded show exception: ${error.runtimeType}');
          if (session.hasShown) {
            session.releaseUi();
          } else {
            complete(RewardedAdOutcome.unavailable);
          }
        }
      }

      unawaited(launch());
      try {
        await session.uiReady;
      } finally {
        lifecycle.dispose();
        uiReturned = true;
      }
      if (rewardEarned) {
        return RewardedAdOutcome.earned;
      }
      return outcome;
    } finally {
      // If the UI deadline expires without native dismissal/failure, keep
      // the lease until the SDK confirms the ad is no longer showing.
      if (activeSession == null || activeSession.isTerminal) {
        _fullscreenBusy = false;
      }
    }
  }

  Future<void> showMatchFinishInterstitialIfNeeded() async {
    if (!_claimFullscreen()) {
      return;
    }

    FullScreenAdSession? activeSession;
    try {
      if (!await _mayRequestAds() || !_isForeground) {
        return;
      }
      final InterstitialAd? ad = _interstitialAd;
      if (ad == null) {
        unawaited(_loadInterstitial());
        return;
      }

      // A reward is consumed only when there is an eligible loaded ad.
      if (_credits.consume()) {
        return;
      }

      _interstitialAd = null;
      final session = FullScreenAdSession(foreground: _isForeground);
      activeSession = session;
      final lifecycle = AppLifecycleListener(
        onStateChange: (state) =>
            session.updateForeground(state == AppLifecycleState.resumed),
      );

      bool uiReturned = false;

      void complete() {
        if (!session.finish()) {
          return;
        }
        if (uiReturned) {
          _fullscreenBusy = false;
        }
        unawaited(_disposeAd(ad));
        unawaited(_loadInterstitial());
      }

      ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
        onAdShowedFullScreenContent: (_) => session.markShown(),
        onAdDismissedFullScreenContent: (_) => complete(),
        onAdFailedToShowFullScreenContent: (_, error) {
          if (!session.isTerminal) {
            _interstitialFailure = Stopwatch()..start();
          }
          AdDiagnostics.event(
            'interstitial show failed: ${error.domain}/${error.code}',
          );
          complete();
        },
      );

      Future<void> launch() async {
        try {
          await ad.show();
        } catch (error) {
          if (!session.isTerminal) {
            _interstitialFailure = Stopwatch()..start();
          }
          AdDiagnostics.event('interstitial show exception: ${error.runtimeType}');
          if (session.hasShown) {
            session.releaseUi();
          } else {
            complete();
          }
        }
      }

      unawaited(launch());
      try {
        await session.uiReady;
      } finally {
        lifecycle.dispose();
        uiReturned = true;
      }
    } finally {
      if (activeSession == null || activeSession.isTerminal) {
        _fullscreenBusy = false;
      }
    }
  }

  bool _isCoolingDown(Stopwatch? failure) {
    return failure != null && failure.elapsed < _loadCooldown;
  }

  Future<void> _loadInterstitial() async {
    if (!await _mayRequestAds()) {
      return;
    }

    if (_interstitialLoading ||
        _interstitialAd != null ||
        !canShowAds ||
        _isCoolingDown(_interstitialFailure)) {
      return;
    }

    _interstitialLoading = true;
    final generation = _consentGeneration;

    try {
      await InterstitialAd.load(
        adUnitId: AdIds.interstitial,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            if (generation != _consentGeneration) {
              unawaited(_disposeAd(ad));
              return;
            }
            _interstitialLoading = false;
            if (!canShowAds) {
              unawaited(_disposeAd(ad));
              return;
            }
            _interstitialFailure = null;
            _interstitialAd = ad;
            AdDiagnostics.event('interstitial loaded');
          },
          onAdFailedToLoad: (LoadAdError error) {
            if (generation != _consentGeneration) {
              return;
            }
            _interstitialLoading = false;
            _interstitialAd = null;
            _interstitialFailure = Stopwatch()..start();
            AdDiagnostics.event('interstitial load failed: ${error.domain}/${error.code}');
          },
        ),
      );
    } catch (error) {
      if (generation != _consentGeneration) {
        return;
      }
      _interstitialLoading = false;
      _interstitialFailure = Stopwatch()..start();
      AdDiagnostics.event('interstitial load exception: ${error.runtimeType}');
    }
  }

  Future<void> _loadRewarded() async {
    if (!await _mayRequestAds()) {
      return;
    }

    if (_rewardedLoading ||
        _rewardedAd != null ||
        !canShowAds ||
        _isCoolingDown(_rewardedFailure)) {
      return;
    }

    _rewardedLoading = true;
    final generation = _consentGeneration;

    try {
      await RewardedAd.load(
        adUnitId: AdIds.rewarded,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            if (generation != _consentGeneration) {
              unawaited(_disposeAd(ad));
              return;
            }
            _rewardedLoading = false;
            if (!canShowAds) {
              unawaited(_disposeAd(ad));
              return;
            }
            _rewardedFailure = null;
            _rewardedAd = ad;
            AdDiagnostics.event('rewarded loaded');
          },
          onAdFailedToLoad: (LoadAdError error) {
            if (generation != _consentGeneration) {
              return;
            }
            _rewardedLoading = false;
            _rewardedAd = null;
            _rewardedFailure = Stopwatch()..start();
            AdDiagnostics.event('rewarded load failed: ${error.domain}/${error.code}');
          },
        ),
      );
    } catch (error) {
      if (generation != _consentGeneration) {
        return;
      }
      _rewardedLoading = false;
      _rewardedFailure = Stopwatch()..start();
      AdDiagnostics.event('rewarded load exception: ${error.runtimeType}');
    }
  }
}
