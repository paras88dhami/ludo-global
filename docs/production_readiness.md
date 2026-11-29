# Production readiness — manual release checks

## AdMob publisher setup (account owner)

1. Sign in at https://admob.google.com/ and open Privacy & messaging.
2. Select European regulations and create a message for Ludo Global.
3. Set the public privacy policy URL to https://paras88dhami.github.io/ludo-privacy/.
4. Review the consent choices, required languages and other applicable regional messages, then publish.
5. Use a registered UMP debug device to test consent in the EEA, UK and Switzerland.
6. Register test devices for Google Mobile Ads. Never click production ads for testing.

Reference: https://developers.google.com/admob/flutter/privacy

### Simulate EEA consent on a registered Android test device

Run the debug app and copy the hashed UMP test-device ID from its log output.
Then run:

```sh
flutter run --dart-define=LUDO_UMP_TEST_DEVICE_ID=YOUR_HASHED_TEST_DEVICE_ID
```

The geography override is debug-only. Release builds ignore this setting. Debug
builds already use demo ad units. For an actual signed release build, configure
AdMob test devices and verify real-region consent behavior without clicking live ads.
To repeat first-install consent, clear only the test app's storage or reinstall it;
this removes local preferences and any saved rewards on that test device.

## Feedback form (account owner)

Create a Google Form titled Ludo Global Feedback. Ask which mode was played, whether a match was completed, whether any issue or crash occurred, and what could be improved. Make contact information optional; do not collect unnecessary personal data. Publish it for responders and copy the responder URL. Test the form as a non-owner before distributing it.

The app has a Send Feedback entry point. It opens a configured Google Form, or an email draft to the existing published contact (parasparepsd@gmail.com). Nothing is sent automatically. If no compatible app is installed, users can copy the address.

Build a signed closed-testing AAB with the actual published form URL:

```sh
flutter build appbundle --release --dart-define=LUDO_FEEDBACK_FORM_URL=YOUR_PUBLISHED_FORM_URL
```

Without the build flag, feedback uses the email fallback. Add the same published form URL to Play Console closed testing feedback details. Review privacy disclosures for any data collected in the form.

## Device testing (not completed by source review or CI)

- [ ] Install signed release on an Android test device.
- [ ] Fresh install, accept consent, verify permitted ads load.
- [ ] Reset test-device consent and decline; confirm gameplay remains accessible and ad requests respect consent.
- [ ] Open Privacy Choices and change choices where required.
- [ ] Launch offline and play both local and computer games.
- [ ] Test Home and match selection with no ad available: no blank ad container.
- [ ] Finish a match in all four supported gameplay combinations.
- [ ] Verify result appears before any full-screen ad.
- [ ] Tap Back: no ad. Tap Play Again: at most one eligible interstitial.
- [ ] Earn rewarded credit using a test ad; verify it skips the next eligible replay ad.
- [ ] Close and reopen the app: verify saved reward balance.
- [ ] Test no-fill, ad dismissal, and network loss.
- [ ] Open How to Play; read both tabs, including small-screen and landscape layout.
- [ ] Open Send Feedback; check email fallback or configured Google Form.
- [ ] Verify privacy policy, Data Safety, target audience, Ads declaration and pre-launch reports.
- [ ] Collect genuine closed-testing feedback and record fixes.

CI covers analyzer and Flutter tests, not the AdMob dashboard, actual SDK consent UI or Android device testing.
