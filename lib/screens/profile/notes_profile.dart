import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../db/db_service.dart';
import '../../ui/sync_ui.dart';
import '../../theme/sync_theme.dart';
import '../../app_state.dart';
import '../notifications/notification_settings.dart';
import '../security/security_center_screen.dart';
import '../welcome/welcome_layout_preview.dart';

// ==========================================================
// SYNCPACE THEME
// ==========================================================

Color _surface(BuildContext context) => context.syncCard;

Color _nestedSurface(BuildContext context) => context.syncTint;

Color _primaryText(BuildContext context) => context.syncInk;

Color _secondaryText(BuildContext context) => context.syncSubtle;

Color _line(BuildContext context) => context.syncLine;

String _avatarEmoji(String avatar) {
  const emojiByAvatar = <String, String>{
    'sloth': '\u{1F9A5}',
    'capybara': '\u{1F9AB}',
    'fox': '\u{1F98A}',
    'bunny': '\u{1F430}',
    'bear': '\u{1F43B}',
    'penguin': '\u{1F427}',
    'cat': '\u{1F431}',
    'deer': '\u{1F98C}',
    'panda': '\u{1F43C}',
    'koala': '\u{1F428}',
    'hamster': '\u{1F439}',
    'owl': '\u{1F989}',
    'dog': '\u{1F436}',
    'raccoon': '\u{1F99D}',
    'hedgehog': '\u{1F994}',
    'duck': '\u{1F986}',
    'frog': '\u{1F438}',
    'squirrel': '\u{1F43F}',
    'otter': '\u{1F9A6}',
    'redPanda': '\u{1F43E}',
  };

  return emojiByAvatar[avatar] ?? emojiByAvatar['sloth']!;
}

String _avatarLabel(String avatar) {
  if (avatar == 'redPanda') return 'Red Panda';
  return '${avatar[0].toUpperCase()}${avatar.substring(1)}';
}

InputDecoration _fieldDecoration(
  BuildContext context, {
  required String label,
  required String hint,
  Widget? prefixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefixIcon,
    filled: true,
    fillColor: _nestedSurface(context),
    labelStyle: TextStyle(color: _secondaryText(context)),
    hintStyle: TextStyle(color: _secondaryText(context)),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: _line(context)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: context.syncAccent,
        width: 1.5,
      ),
    ),
  );
}

// ==========================================================
// PROFILE TAB
// ==========================================================

class ProfileTab extends StatefulWidget {
  const ProfileTab({
    super.key,
    required this.onOpenTaskCollection,
  });

  final ValueChanged<String> onOpenTaskCollection;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  static const List<String> avatars = [
    'sloth',
    'capybara',
    'fox',
    'bunny',
    'bear',
    'penguin',
    'cat',
    'deer',
    'panda',
    'koala',
    'hamster',
    'owl',
    'dog',
    'raccoon',
    'hedgehog',
    'duck',
    'frog',
    'squirrel',
    'otter',
    'redPanda',
  ];

  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
      children: [
        Text(
          'My Profile',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: _primaryText(context),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Manage your account and app settings.',
          style: TextStyle(
            color: _secondaryText(context),
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 22),

        // PROFILE CARD
        Card(
          color: _surface(context),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 112,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: context.syncTint,
                        child: Text(
                          _avatarEmoji(appState.avatar),
                          style: const TextStyle(fontSize: 42),
                        ),
                      ),
                      const SizedBox(height: 9),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _saving ? null : _editProfile,
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 17,
                          ),
                          label: Text(
                            _saving ? 'Saving...' : 'Edit Profile',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                          ),
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.standard,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 9,
                            ),
                            minimumSize: const Size(0, 38),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        appState.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '@${appState.username}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: _secondaryText(context),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        appState.email,
                        style: TextStyle(
                          fontSize: 12,
                          color: _secondaryText(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),
        _sectionTitle(context, 'TASK MANAGEMENT'),
        const SizedBox(height: 8),
        Card(
          color: _surface(context),
          child: Column(
            children: [
              _profileTile(
                context: context,
                icon: Icons.inventory_2_outlined,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'Archived Tasks',
                subtitle: 'View and restore tasks you have archived.',
                onTap: () => widget.onOpenTaskCollection('Archived'),
              ),
              Divider(
                height: 1,
                color: _secondaryText(context).withValues(alpha: 0.18),
              ),
              _profileTile(
                context: context,
                icon: Icons.delete_outline_rounded,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'Deleted Tasks',
                subtitle: 'Restore deleted tasks or permanently remove them.',
                onTap: () => widget.onOpenTaskCollection('Deleted'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),
        _sectionTitle(context, 'NOTIFICATIONS & REMINDERS'),
        const SizedBox(height: 8),
        Card(
          color: _surface(context),
          child: _profileTile(
            context: context,
            icon: Icons.notifications_active_outlined,
            iconColor: context.syncAccent,
            iconBackground: context.syncAccent.withValues(alpha: 0.15),
            title: 'Notification Settings',
            subtitle: 'Enable notifications and task reminders.',
            onTap: _openNotificationSettings,
          ),
        ),

        const SizedBox(height: 18),
        _sectionTitle(context, 'APPEARANCE & THEMES'),
        const SizedBox(height: 8),
        Card(
          color: _surface(context),
          child: _profileTile(
            context: context,
            icon: Icons.palette_outlined,
            iconColor: context.syncAccent,
            iconBackground: context.syncAccent.withValues(alpha: 0.15),
            title: 'Appearance & Themes',
            subtitle: 'Choose your appearance and favorite color theme.',
            onTap: _showAppearanceThemes,
          ),
        ),

        const SizedBox(height: 18),
        _sectionTitle(context, 'APP INFORMATION'),
        const SizedBox(height: 8),
        Card(
          color: _surface(context),
          child: Column(
            children: [
              _profileTile(
                context: context,
                icon: Icons.menu_book_outlined,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'SyncPace Tutorial',
                subtitle: 'Learn how to use the main app features.',
                onTap: _showTutorial,
              ),
              Divider(
                height: 1,
                color: _secondaryText(context).withValues(alpha: 0.18),
              ),
              _profileTile(
                context: context,
                icon: Icons.info_outline_rounded,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'Disclaimer',
                subtitle: 'Read about the purpose and limitations of SyncPace.',
                onTap: _showDisclaimer,
              ),
              Divider(
                height: 1,
                color: _secondaryText(context).withValues(alpha: 0.18),
              ),
              _profileTile(
                context: context,
                icon: Icons.privacy_tip_outlined,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'Privacy Policy',
                subtitle:
                    'Read how your information is collected and protected.',
                onTap: _showPrivacyPolicy,
              ),
              Divider(
                height: 1,
                color: _secondaryText(context).withValues(alpha: 0.18),
              ),
              _profileTile(
                context: context,
                icon: Icons.security_outlined,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'Security Center',
                subtitle: 'Review security guidance and report a concern.',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SecurityCenterScreen(),
                  ),
                ),
              ),
              Divider(
                height: 1,
                color: _secondaryText(context).withValues(alpha: 0.18),
              ),
              _profileTile(
                context: context,
                icon: Icons.gavel_outlined,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'Terms & Conditions',
                subtitle: 'View the terms for using SyncPace.',
                onTap: _showTermsAndConditions,
              ),
              Divider(
                height: 1,
                color: _secondaryText(context).withValues(alpha: 0.18),
              ),
              _profileTile(
                context: context,
                icon: Icons.info_outline_rounded,
                iconColor: context.syncAccent,
                iconBackground: context.syncAccent.withValues(alpha: 0.15),
                title: 'About SyncPace',
                subtitle:
                    'App information, developer details and version 1.0.0.',
                onTap: _showAboutSyncPace,
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),
        Card(
          color: _surface(context),
          child: Column(
            children: [
              _profileTile(
                context: context,
                icon: Icons.logout,
                iconColor: Theme.of(context).colorScheme.primary,
                iconBackground: context.syncWarmTint,
                title: 'Log Out',
                subtitle: 'Sign out of your SyncPace account.',
                onTap: _logout,
              ),
              Divider(
                height: 1,
                color: _secondaryText(context).withValues(alpha: 0.18),
              ),
              _profileTile(
                context: context,
                icon: Icons.delete_forever_outlined,
                iconColor: Colors.red,
                iconBackground: Colors.red.withValues(alpha: 0.10),
                title: 'Delete Account',
                subtitle:
                    'Permanently delete your account and associated data.',
                onTap: _deleteAccount,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            'SyncPace Ã‚Â· Find your balance.',
            style: TextStyle(
              color: _secondaryText(context),
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------
  // EXAM CARD
  // --------------------------------------------------------

  // --------------------------------------------------------
  // EDIT PROFILE
  // --------------------------------------------------------

  Future<void> _editProfile() async {
    final usernameController = TextEditingController(
      text: appState.username,
    );
    final nameController = TextEditingController(
      text: appState.displayName,
    );

    String avatar =
        avatars.contains(appState.avatar) ? appState.avatar : 'sloth';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: _surface(context),
              title: Text(
                'Edit Profile',
                style: TextStyle(color: _primaryText(context)),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: usernameController,
                      textCapitalization: TextCapitalization.none,
                      style: TextStyle(color: _primaryText(context)),
                      decoration: _fieldDecoration(
                        context,
                        label: 'Username',
                        hint: 'At least 3 characters',
                        prefixIcon: const Icon(Icons.alternate_email),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      style: TextStyle(color: _primaryText(context)),
                      decoration: _fieldDecoration(
                        context,
                        label: 'Display name',
                        hint: 'Enter your name',
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Choose Avatar',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _primaryText(context),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 320,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: avatars.map((item) {
                          final selected = avatar == item;

                          return SizedBox(
                            width: 74,
                            height: 78,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                setDialogState(() => avatar = item);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? context.syncAccent
                                          .withValues(alpha: 0.18)
                                      : _nestedSurface(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? context.syncAccent
                                        : _line(context),
                                    width: selected ? 2 : 1,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 5,
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          _avatarEmoji(item),
                                          style: const TextStyle(fontSize: 27),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _avatarLabel(item),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: selected
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                            color: _primaryText(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (selected)
                                      Positioned(
                                        top: 2,
                                        right: 2,
                                        child: Icon(
                                          Icons.check_circle,
                                          size: 13,
                                          color: context.syncAccent,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      final username = usernameController.text.trim();
      final displayName = nameController.text.trim();

      if (username.length < 3 || displayName.isEmpty) {
        _showMessage(
          'Enter a username with at least 3 characters and a display name.',
        );
      } else {
        setState(() => _saving = true);

        try {
          await appState.updateProfile(
            username: username,
            displayName: displayName,
            avatar: avatar,
          );

          if (mounted) {
            setState(() {});
            _showMessage('Profile updated successfully!');
          }
        } catch (e) {
          _showMessage('Error updating profile: $e');
        } finally {
          if (mounted) setState(() => _saving = false);
        }
      }
    }

    usernameController.dispose();
    nameController.dispose();
  }

  // --------------------------------------------------------
  // EDIT STUDY PREFERENCES AND EXAM
  // --------------------------------------------------------

  // APPEARANCE & THEMES
  // --------------------------------------------------------

  String _themeDisplayName(String id) {
    return switch (id) {
      'midnightMagic' => 'Midnight Magic',
      'cosmicBlue' => 'Cosmic Blue',
      'emeraldNight' => 'Emerald Night',
      'deepForest' => 'Deep Forest',
      'royalPlum' => 'Royal Plum',
      'oceanDepths' => 'Ocean Depths',
      'cherryNoir' => 'Cherry Noir',
      'obsidian' => 'Obsidian',
      'arcticDusk' => 'Arctic Dusk',
      'emberGlow' => 'Ember Glow',
      'mysticTeal' => 'Mystic Teal',
      'sapphireDream' => 'Sapphire Dream',
      'amethyst' => 'Amethyst',
      'crimsonVelvet' => 'Crimson Velvet',
      'mochaNight' => 'Mocha Night',
      'cyberLime' => 'Cyber Lime',
      'galaxyRose' => 'Galaxy Rose',
      _ => 'Midnight Magic',
    };
  }

  Future<void> _showAppearanceThemes() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
            final currentMode = appState.appearanceMode;
            final currentTheme = appState.colorTheme;

            final palettes = SyncTheme.palettes.entries.toList(
              growable: false,
            );

            Future<void> updateAppearance({
              String? appearanceMode,
              String? colorTheme,
            }) async {
              try {
                await appState.updatePreferences(
                  appearanceMode: appearanceMode,
                  colorTheme: colorTheme,
                );

                if (mounted) {
                  setSheetState(() {});
                }
              } catch (e) {
                _showMessage('Could not save appearance settings: $e');
              }
            }

            return Container(
              height: MediaQuery.of(sheetContext).size.height * 0.80,
              decoration: BoxDecoration(
                color: sheetContext.syncCard,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Appearance & Themes',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: sheetContext.syncInk,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Make SyncPace feel like your space.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: sheetContext.syncSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: Icon(
                              Icons.close_rounded,
                              color: sheetContext.syncSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 5),
                      child: Text(
                        'APPEARANCE MODE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: sheetContext.syncSubtle,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _appearanceModeChip(
                            context: sheetContext,
                            label: 'Light',
                            icon: Icons.light_mode_outlined,
                            value: 'light',
                            selected: currentMode == 'light',
                            onSelected: () => updateAppearance(
                              appearanceMode: 'light',
                            ),
                          ),
                          _appearanceModeChip(
                            context: sheetContext,
                            label: 'Dark',
                            icon: Icons.dark_mode_outlined,
                            value: 'dark',
                            selected: currentMode == 'dark',
                            onSelected: () => updateAppearance(
                              appearanceMode: 'dark',
                            ),
                          ),
                          _appearanceModeChip(
                            context: sheetContext,
                            label: 'System',
                            icon: Icons.settings_brightness_outlined,
                            value: 'system',
                            selected: currentMode == 'system',
                            onSelected: () => updateAppearance(
                              appearanceMode: 'system',
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'COLOR THEMES',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: sheetContext.syncSubtle,
                              ),
                            ),
                          ),
                          Text(
                            '${palettes.length} themes',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sheetContext.syncSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
                        itemCount: palettes.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 5),
                        itemBuilder: (context, index) {
                          final entry = palettes[index];
                          final palette = entry.value[isDark ? 1 : 0];
                          final selected = currentTheme == entry.key;

                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () => updateAppearance(
                                colorTheme: entry.key,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.accent.withValues(alpha: 0.12)
                                      : sheetContext.syncTint.withValues(
                                          alpha: 0.45,
                                        ),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: selected
                                        ? palette.accent
                                        : sheetContext.syncLine,
                                    width: selected ? 1.5 : 0.8,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: palette.background,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: palette.accent.withValues(
                                            alpha: 0.5,
                                          ),
                                        ),
                                      ),
                                      child: Center(
                                        child: Container(
                                          width: 15,
                                          height: 15,
                                          decoration: BoxDecoration(
                                            color: palette.accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _themeDisplayName(entry.key),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: sheetContext.syncInk,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            isDark
                                                ? 'Deep and comfortable'
                                                : 'Soft and balanced',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: sheetContext.syncSubtle,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (selected)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: palette.accent,
                                        size: 19,
                                      )
                                    else
                                      Icon(
                                        Icons.circle_outlined,
                                        color: sheetContext.syncSubtle
                                            .withValues(alpha: 0.45),
                                        size: 18,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _appearanceModeChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required String value,
    required bool selected,
    required Future<void> Function() onSelected,
  }) {
    return ChoiceChip(
      visualDensity: const VisualDensity(
        horizontal: -2,
        vertical: -2,
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      avatar: Icon(
        icon,
        size: 15,
        color: selected ? context.syncAccent : context.syncSubtle,
      ),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: context.syncAccent.withValues(alpha: 0.16),
      backgroundColor: context.syncTint,
      side: BorderSide(
        color: selected ? context.syncAccent : context.syncLine,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        color: selected ? context.syncAccent : context.syncInk,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => onSelected(),
    );
  }
  // --------------------------------------------------------
  // TUTORIAL
  // --------------------------------------------------------

  void _showTutorial() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface(dialogContext),
        surfaceTintColor: Colors.transparent,
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
        contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: dialogContext.syncAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: dialogContext.syncAccent,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'SyncPace Tutorial',
                    style: TextStyle(
                      color: _primaryText(dialogContext),
                      fontWeight: FontWeight.w800,
                      fontSize: 19,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Your guide to a more balanced day',
              style: TextStyle(
                color: dialogContext.syncAccent,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Explore the tools that help you plan your work, stay focused, '
                  'track your progress, and make time for your well-being.',
                  style: TextStyle(
                    color: _secondaryText(dialogContext),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                _TutorialItem(
                  step: '01',
                  icon: Icons.home_rounded,
                  title: 'Home Dashboard',
                  description:
                      'Start here for your daily overview. Check your calendar '
                      'and daily balance, review scheduled activities, see '
                      'overdue tasks, and find what is coming up next. Select '
                      'a calendar date to review that day.',
                ),
                _TutorialItem(
                  step: '02',
                  icon: Icons.event_note_rounded,
                  title: 'Planner & Notes',
                  description:
                      'Create tasks and organize your schedule. Add due dates, '
                      'start and end times, subtasks, repeating schedules, '
                      'colors, and reminders. Use Notes to keep important '
                      'study information organized alongside your planning.',
                ),
                _TutorialItem(
                  step: '03',
                  icon: Icons.timer_rounded,
                  title: 'Focus Timer',
                  description:
                      'Start a focused study session and use your break '
                      'intervals to rest. Adjust your focus and break '
                      'durations in your preferences. Your completed focus '
                      'sessions contribute to your activity records.',
                ),
                _TutorialItem(
                  step: '04',
                  icon: Icons.favorite_rounded,
                  title: 'Wellness Check-ins',
                  description:
                      'Take a moment to check in with yourself. Record how '
                      'you feel, reflect on your day, and review previous '
                      'check-ins. Use these reflections to become more aware '
                      'of your study-life balance.',
                ),
                _TutorialItem(
                  step: '05',
                  icon: Icons.insights_rounded,
                  title: 'Progress',
                  description:
                      'Review your weekly and monthly activity. Follow your '
                      'completed tasks and focus sessions to understand your '
                      'habits and recognize your progress over time.',
                ),
                _TutorialItem(
                  step: '06',
                  icon: Icons.person_rounded,
                  title: 'Profile & Settings',
                  description:
                      'Manage your profile, account preferences, appearance, '
                      'themes, and notification settings. You can also open '
                      'Archived Tasks to restore archived items and Deleted '
                      'Tasks to restore or permanently remove deleted items.',
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: dialogContext.syncAccent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: dialogContext.syncAccent.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.spa_rounded,
                        color: dialogContext.syncAccent,
                        size: 21,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'A gentle reminder: SyncPace is not about doing '
                          'everything at once. Make progress at your own '
                          'pace, take breaks, and give yourself time to rest.',
                          style: TextStyle(
                            color: _primaryText(dialogContext),
                            fontSize: 12,
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dialogContext.syncAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Got it!',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
  // --------------------------------------------------------
  // WELLNESS
  // --------------------------------------------------------

  void _showDisclaimer() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface(dialogContext),
        title: Text(
          'Disclaimer',
          style: TextStyle(color: _primaryText(dialogContext)),
        ),
        content: SingleChildScrollView(
          child: Text(
            'SyncPace is a student productivity and wellness support '
            'application. Its study schedules, reminders, progress '
            'summaries, and wellness check-ins are intended for general '
            'informational and organizational purposes only. They are '
            'not a substitute for professional medical, mental health, '
            'academic, or other professional advice. Always use your '
            'own judgment and seek appropriate professional support '
            'when needed.',
            style: TextStyle(
              color: _secondaryText(dialogContext),
              height: 1.5,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyPolicy() {
    _showInformationDialog(
      title: 'Privacy Policy',
      content:
          'SyncPace is a student productivity and wellness support app.\n\n'
          'Information stored by SyncPace may include your username, '
          'display name, email address, avatar, tasks, notes, focus-session '
          'records, wellness check-ins, notification history, and app '
          'preferences.\n\n'
          "These records are stored in the app's local Couchbase Lite "
          "database on your device and are used to provide the app's "
          'features, such as planning, focus tracking, progress summaries, '
          'and wellness check-ins.\n\n'
          'Firebase Authentication is used to manage account registration, '
          'sign-in, and email verification. Firebase Messaging supports '
          'push notifications. These services may process relevant '
          'information under their own privacy policies.\n\n'
          'SyncPace may request notification permissions so it can deliver '
          'task reminders and focus notifications. You can manage these '
          'permissions through your device settings and the app notification '
          'settings.\n\n'
          'An in-app data backup and restore feature is not currently '
          'available. Deleting your account is intended to remove the '
          'associated Firebase account and the account records stored '
          'by SyncPace on this device.\n\n'
          'Do not enter information that you do not want stored in the app. '
          'For questions about this policy, contact the SyncPace '
          'development team.',
    );
  }

  void _showTermsAndConditions() {
    _showInformationDialog(
      title: 'Terms & Conditions',
      content:
          'By using SyncPace, you agree to use the application responsibly '
          'and for its intended student productivity and wellness-support '
          'purposes.\n\n'
          'You are responsible for keeping your account credentials secure '
          'and for the accuracy of the information you enter, including '
          'tasks, schedules, notes, and wellness check-ins.\n\n'
          'SyncPace provides organizational tools, reminders, focus '
          'tracking, and general wellness features. It does not guarantee '
          'academic results, productivity outcomes, or improvements in '
          'well-being. It is not a substitute for professional medical, '
          'mental health, academic, or other professional advice.\n\n'
          'You should use your own judgment when following schedules, '
          'recommendations, and reminders. Seek qualified assistance when '
          'needed.\n\n'
          'You must not misuse the application, attempt unauthorized access, '
          'or interfere with its normal operation.\n\n'
          'Features may be updated, changed, or discontinued as SyncPace '
          'continues to develop. The application is provided for general '
          'use without a guarantee that it will always be available or '
          'error-free.',
    );
  }

  void _showAboutSyncPace() {
    _showInformationDialog(
      title: 'About SyncPace',
      content: 'SyncPace\n'
          'Study smart. Live balanced.\n\n'
          'SyncPace is a student study-life balance application designed '
          'to help students organize tasks, manage focus sessions, monitor '
          'progress, and reflect on their wellness.\n\n'
          'Developer: Matcha Latteee\n'
          'Version: 1.0.0',
    );
  }

  void _showInformationDialog({
    required String title,
    required String content,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface(dialogContext),
        title: Text(
          title,
          style: TextStyle(color: _primaryText(dialogContext)),
        ),
        content: SingleChildScrollView(
          child: Text(
            content,
            style: TextStyle(
              color: _secondaryText(dialogContext),
              height: 1.5,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openNotificationSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationSettingsScreen(),
      ),
    );
  }

  // --------------------------------------------------------
  // DELETE ACCOUNT
  // --------------------------------------------------------

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface(dialogContext),
        title: Text(
          'Delete Account?',
          style: TextStyle(color: _primaryText(dialogContext)),
        ),
        content: Text(
          'This permanently deletes your SyncPace account, tasks, notes, '
          'focus history, wellness check-ins, notifications, and settings. '
          'This action cannot be undone.',
          style: TextStyle(color: _secondaryText(dialogContext)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final passwordController = TextEditingController();

    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface(dialogContext),
        title: Text(
          'Confirm Your Password',
          style: TextStyle(color: _primaryText(dialogContext)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your current password to permanently delete your account.',
              style: TextStyle(color: _secondaryText(dialogContext)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              autofocus: true,
              decoration: _fieldDecoration(
                dialogContext,
                label: 'Password',
                hint: 'Enter your password',
                prefixIcon: const Icon(Icons.lock_outline),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, passwordController.text);
            },
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    passwordController.dispose();

    if (password == null || password.isEmpty || !mounted) return;

    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null || firebaseUser.email == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your session expired. Please log in again.'),
        ),
      );
      return;
    }

    // Capture identifiers before deleting the Firebase account.
    final accountUid = appState.uid;
    final firebaseUid = firebaseUser.uid;
    var firebaseAccountDeleted = false;

    try {
      final credential = EmailAuthProvider.credential(
        email: firebaseUser.email!,
        password: password,
      );

      await firebaseUser.reauthenticateWithCredential(credential);

      // Save the recovery marker before deleting the Firebase account.
      await DbService.instance.beginAccountDeletion(
        uid: accountUid,
        firebaseUid: firebaseUid,
      );

      await firebaseUser.delete();
      firebaseAccountDeleted = true;

      // Confirm Firebase deletion before local data cleanup.
      await DbService.instance.confirmAccountDeletion(
        uid: accountUid,
        firebaseUid: firebaseUid,
      );

      await DbService.instance.deleteAccountData(
        uid: accountUid,
        firebaseUid: firebaseUid,
      );

      await appState.completeAccountDeletion();

      return;
    } on FirebaseAuthException catch (e) {
      if (firebaseAccountDeleted) {
        await appState.completeAccountDeletion();

        debugPrint(
          'Account deleted; remaining local cleanup will be retried '
          'during the next app startup.',
        );
        return;
      }

      if (!mounted) return;

      final message =
          e.code == 'wrong-password' || e.code == 'invalid-credential'
              ? 'Incorrect password. Please try again.'
              : e.message ?? 'Could not delete your account. Please try again.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (firebaseAccountDeleted) {
        await appState.completeAccountDeletion();

        debugPrint(
          'Account deleted; remaining local cleanup will be retried '
          'during the next app startup.',
        );
        return;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }
  // --------------------------------------------------------
  // LOGOUT
  // --------------------------------------------------------

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface(dialogContext),
        title: Text(
          'Log Out?',
          style: TextStyle(color: _primaryText(dialogContext)),
        ),
        content: Text(
          'Are you sure you want to log out of your account?',
          style: TextStyle(color: _secondaryText(dialogContext)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await appState.logout();
      return;
    }
  }

  // --------------------------------------------------------
  // SHARED WIDGETS
  // --------------------------------------------------------

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.7,
        color: _secondaryText(context),
      ),
    );
  }

  Widget _profileTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(
        horizontal: -2,
        vertical: -2,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 2,
      ),
      minVerticalPadding: 4,
      horizontalTitleGap: 10,
      leading: CircleAvatar(
        radius: 17,
        backgroundColor: iconBackground,
        child: Icon(
          icon,
          color: iconColor,
          size: 18,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: _primaryText(context),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 11,
          color: _secondaryText(context),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        size: 19,
        color: _secondaryText(context),
      ),
      onTap: onTap,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _TutorialItem extends StatelessWidget {
  const _TutorialItem({
    required this.step,
    required this.icon,
    required this.title,
    required this.description,
  });

  final String step;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.syncTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.syncLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.syncAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                step,
                style: TextStyle(
                  color: context.syncAccent,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: 17,
                      color: context.syncAccent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: _primaryText(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    color: _secondaryText(context),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ==========================================================
// DATE HELPERS
// ==========================================================

String _formatDate(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}






