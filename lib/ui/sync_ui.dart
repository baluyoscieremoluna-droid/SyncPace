import 'package:material_ui/material_ui.dart';

import '../theme/sync_theme.dart';

extension SyncUI on BuildContext {
  SyncPalette get syncPalette => Theme.of(this).extension<SyncPalette>()!;

  bool get isSyncDark => Theme.of(this).brightness == Brightness.dark;

  Color get syncCard => syncPalette.card;
  Color get syncCard2 => syncPalette.nested;
  Color get syncInk => syncPalette.ink;
  Color get syncSubtle => syncPalette.subtle;
  Color get syncAccent => syncPalette.accent;
  Color get syncTint => syncPalette.nested;
  Color get syncWarmTint => syncPalette.warmTint;
  Color get syncLine => syncPalette.line;
}
