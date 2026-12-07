import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_nav_bar.dart';
import '../archive/archive_screen.dart';
import '../home/home_screen.dart';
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

  @override
  void initState() {
    super.initState();
    // İlk açılışta "Nasıl oynanır" bir kez gösterilir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prefs = ref.read(sharedPreferencesProvider);
      if (!mounted || (prefs.getBool(_tutorialSeenKey) ?? false)) return;
      prefs.setBool(_tutorialSeenKey, true);
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const HowToPlayScreen()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
    );
  }
}
