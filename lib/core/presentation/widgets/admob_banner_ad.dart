import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AdMobBannerAd extends HookConsumerWidget {
  const AdMobBannerAd({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bannerAdRef = useRef<BannerAd?>(null);
    final isLoaded = useState(false);

    // テスト用広告ユニットID
    final adUnitId = Platform.isAndroid
        ? 'ca-app-pub-3940256099942544/6300978111'
        : 'ca-app-pub-3940256099942544/2934735716';

    void loadAd() {
      bannerAdRef.value?.dispose();
      bannerAdRef.value = BannerAd(
        adUnitId: adUnitId,
        request: const AdRequest(),
        size: AdSize.banner,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            isLoaded.value = true;
          },
          onAdFailedToLoad: (ad, err) {
            debugPrint('BannerAd failed to load: $err');
            ad.dispose();
            isLoaded.value = false;
          },
        ),
      )..load();
    }

    useEffect(() {
      loadAd();
      
      // 30秒ごとにリロード
      final timer = Timer.periodic(const Duration(seconds: 30), (timer) {
        loadAd();
      });
      
      return () {
        timer.cancel();
        bannerAdRef.value?.dispose();
      };
    }, []);

    if (!isLoaded.value || bannerAdRef.value == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: bannerAdRef.value!.size.width.toDouble(),
      height: bannerAdRef.value!.size.height.toDouble(),
      alignment: Alignment.center,
      child: AdWidget(ad: bannerAdRef.value!),
    );
  }
}
