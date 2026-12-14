# AdMob reliability and production verification

## Incident and boundaries

On December 14, 2026 the publisher reported missing production ads. Account
resubmission and Play Store linking were completed separately; account approval,
app readiness and app-ads.txt crawler verification remained pending. The exact
account rejection reason was not disclosed. This change cannot approve an account
or guarantee ad fill. It does not change application/ad-unit IDs, consent choices,
ad placements, match results, reward-credit rules, or dependencies.

## What changed and why

| Area | Previous problem | Change |
| --- | --- | --- |
| Banner | Early size/consent exits could leave the load flag stuck | A request-generation gate releases failed requests, rejects stale callbacks, prevents concurrent loads and resets on width/consent invalidation |
| Banner | Temporary failures had no controlled recovery | One delayed retry (60 seconds), fresh consent check, 30-second load deadline, cancellation and disposal on invalidation; no scheduled retry offscreen/background |
| Initialization | SDK exceptions were swallowed and initialization was never retried | Serialize SDK startup, log failures, allow one recovery after 30 seconds or a subsequent foreground resume, recheck UMP permission |
| Interstitial/rewarded | Load errors were hidden; repeated actions could keep trying immediately | Local error-domain/code diagnostics and a 60-second cooldown after load/show failures; subsequent eligible actions may retry, never a timer-driven full-screen show |
| Consent | Release failures were hard to distinguish | Local status/error-code logs; consent remains fail-closed; full-screen callbacks from a revoked consent generation are discarded |
| Cleanup | Pending banner and stale callbacks could leak or corrupt state | Explicit owned-ad disposal, timer cancellation and generation checks |

The retry timings are engineering defaults, not Google-mandated values. There are
no new dependencies or remote telemetry. A native SDK initialization call that
never returns is not forcibly retried (avoids concurrent SDK initialization).
Full-screen native callback and consent-form behavior require real device testing. A missing full-screen load callback is not forcibly retried in this patch.

## Automated checks

From the repository root:

```sh
flutter pub get
flutter analyze
flutter test test/core/banner_request_gate_test.dart
flutter test test/core/ad_responsiveness_test.dart
flutter test
```

The new gate tests cover overlapping requests, early failure, bounded retry budget,
stale callbacks, duplicate terminal events and reset. Existing tests cover native
full-screen session responsiveness and reward credits. They do not emulate the
Google ad server, UMP UI, or native SDK initialization. CI/device results must be
recorded independently; a test committed to the repository is not a passed test.

## Manual Android acceptance tests

Use debug demo ad units first. Register the physical Android device as a test
device in AdMob before testing the signed release with real ad-unit IDs. Never
click your own live ads, repeatedly force impressions, or bypass consent.

| Scenario | Expected |
| --- | --- |
| Fresh install, online | Game opens; consent flow completes; SDK starts only if UMP permits; banners appear when test fill is available |
| Offline startup | Game stays playable; no blank ad container or crash |
| Reconnect after an initial failure | If consent permits, bounded retry/next eligible action can load; no rapid request loop |
| No fill or invalid ad configuration | Error domain/code logged; gameplay unaffected; cooldown applies |
| Rotate or leave Home while banner is loading | Old request invalidated on size change/disposal; no stale UI update, duplicate banner, or leaked timer |
| Change privacy choices | If UMP no longer permits requests, loaded banners/full-screen cache are cleared and subsequent requests remain blocked |
| Full-screen ad unavailable | Replay/reward path stays responsive; no fake reward credit |
| Rewarded test ad completed | Exactly one credit on SDK reward callback; dismiss without reward grants none |
| All supported game modes | Result shown before replay interstitial, Back behavior unchanged |
| Background during banner retry | No timer-triggered banner request in background; no crash |
| Signed release | Test device sees test-marked ads when available; production IDs remain unchanged |

## Capture diagnostic evidence

Connect the registered Android device and reproduce:

```sh
adb devices
adb logcat -c
adb logcat -v time -s flutter Ads
```

Search for `[LudoAds]`. Expected messages include `canRequestAds=true`,
`SDK initialized`, `banner loaded`, or an error domain/code for failed requests.
If consent is unavailable, do not force an ad request. Use the actual SDK error
and Ad Inspector to distinguish network/no-fill/configuration errors from account
or app restrictions. Do not share device identifiers, raw SDK response data,
personal details or payment information in an issue.

Ad Inspector: register a test device and configure a supported gesture in AdMob
to open it on-device; no production UI or programmatic inspector entry point is
added in this patch. See https://developers.google.com/admob/flutter/ad-inspector.

## Dashboard checks (account owner)

- AdMob Home: publisher account approved and payments profile complete.
- Apps > Ludo Global: Google Play linked and app status Ready.
- Apps > app-ads.txt: crawler verifies the authorized publisher entry.
- Policy Center: inspect Issues and Disapproved apps.
- Reports: check requests, matched requests and impressions after approval.

References: https://support.google.com/admob/answer/9905175 and
https://support.google.com/admob/answer/9989980.
See also [production readiness](production_readiness.md).
