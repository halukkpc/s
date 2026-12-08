import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/content_column.dart';

import '../../core/utils/tr_date.dart';
import '../../core/widgets/app_nav_bar.dart';
import '../archive/archive_screen.dart';
import '../game/presentation/game_launcher.dart';
import '../home/home_screen.dart';
import '../reminder/reminder_service.dart';
import '../settings/settings_controller.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';
import '../tutorial/how_to_play_screen.dart';

/// Alt menülü ana iskelet: Oyna · Arşiv · İstatistik · Ayarlar.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  static const _tutorialSeenKey = 'tutorial.seen';

  int _index = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Arka plandan dönünce tarih ve bildirim izni yeniden okunur (gece yarısı
    // geçmiş ya da izin telefon ayarlarından değişmiş olabilir).
    _lifecycle = AppLifecycleListener(onResume: _refreshOnResume);
    // İlk açılışta "Nasıl oynanır" bir kez gösterilir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Uygulama bildirimle açıldıysa istek iskelet kurulmadan gelmiş olabilir.
      if (ref.read(openDailyRequestProvider)) {
        _openDailyFromNotification();
        return;
      }
      final prefs = ref.read(sharedPreferencesProvider);
      if (!mounted || (prefs.getBool(_tutorialSeenKey) ?? false)) return;
      prefs.setBool(_tutorialSeenKey, true);
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const HowToPlayScreen()));
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshOnResume() {
    ref
      ..invalidate(todayProvider)
      ..invalidate(notificationsAllowedProvider);
  }

  /// Hatırlatma bildirimine dokunuldu: açık sayfaları kapatıp Oyna sekmesine
  /// döner ve bugünün bulmacasını açar (yarım kaldıysa devam eder).
  void _openDailyFromNotification() {
    ref.read(openDailyRequestProvider.notifier).consume();
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _index = 0);
    // Uygulama gece boyunca arka planda kaldıysa "bugün" eskimiş olabilir.
    ref.invalidate(todayProvider);
    GameLauncher.openDaily(context, ref, ref.read(todayProvider));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(openDailyRequestProvider, (_, requested) {
      if (requested) _openDailyFromNotification();
    });

    return ContentColumn(
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: const [
            HomeScreen(),
            ArchiveScreen(),
            StatsScreen(),
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: AppNavBar(
          currentIndex: _index,
          onTap: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}
