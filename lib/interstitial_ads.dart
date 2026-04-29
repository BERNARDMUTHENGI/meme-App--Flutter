import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'dart:io';

import 'package:memes_app/global.dart';

class InterstitialAdManager {
  static InterstitialAd? _interstitialAd;
  static String interstitialUnit = "ca-app-pub-9837009604374958/8229170381";
  static String interstitialTestUnit = 'ca-app-pub-3940256099942544/1033173712';
  static String iphoneUnit = 'ca-app-pub-3940256099942544/4411468910';

  // // Replace this test ad unit with your own ad unit.
  // static final String adUnitId = Platform.isAndroid
  //     ? 'ca-app-pub-3940256099942544/1033173712'
  //     : 'ca-app-pub-3940256099942544/4411468910';

  /// Load a new interstitial ad
  static void loadAd() {
    InterstitialAd.load(
      adUnitId: Platform.isAndroid ? debug ? interstitialTestUnit: interstitialUnit: iphoneUnit,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose(); // Dispose the old ad
              loadAd(); // Load a new ad
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose(); // Dispose the ad
              loadAd(); // Reload on failure
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialAd = null; // Handle ad load failure
        },
      ),
    );
  }

  /// Show the interstitial ad
  static void showAd() {
    if (_interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null; // Clear the reference to prevent reuse
    } else {
      print('');
    }
  }
}