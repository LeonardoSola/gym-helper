import 'package:flutter_test/flutter_test.dart';
import 'package:repouset/pages/home_page.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  group('openPrivacyAndTerms', () {
    test('returns true when the launcher opens the privacy URL', () async {
      Uri? opened;
      LaunchMode? usedMode;
      final ok = await openPrivacyAndTerms(
        launcher: (url, {required LaunchMode mode}) async {
          opened = url;
          usedMode = mode;
          return true;
        },
      );
      expect(ok, isTrue);
      expect(opened, HomePage.privacyUrl);
      expect(usedMode, LaunchMode.externalApplication);
    });

    test('returns false when the launcher reports failure', () async {
      final ok = await openPrivacyAndTerms(
        launcher: (url, {required LaunchMode mode}) async => false,
      );
      expect(ok, isFalse);
    });

    test('swallows launcher exceptions instead of throwing', () async {
      final ok = await openPrivacyAndTerms(
        launcher: (url, {required LaunchMode mode}) async {
          throw Exception('no browser on this Wear OS device');
        },
      );
      expect(ok, isFalse);
    });
  });
}
