import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Metni telefonun paylaşım menüsüyle paylaşır. [origin] iPad'de menünün
/// çıkacağı yer. Testlerde override edilir.
typedef ShareText = Future<void> Function(String text, {Rect? origin});

final shareTextProvider = Provider<ShareText>(
  (ref) =>
      (text, {origin}) => SharePlus.instance.share(
        ShareParams(text: text, sharePositionOrigin: origin),
      ),
);
