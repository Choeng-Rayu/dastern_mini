import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/settings_provider.dart';
import '../../l10n/app_localizations.dart';
import '../../services/notification_service.dart';

/// Settings screen with app preferences, feedback, and about info
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final settingsProvider = context.watch<SettingsProvider>();
    final notificationService =
        Provider.of<NotificationService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        centerTitle: true,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: const DecorationImage(
                  image: AssetImage('assets/dastern_mini_icon.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // App Settings Section
          _buildSectionHeader(theme, Icons.palette, 'Appearance'),
          Card(
            child: Column(
              children: [
                // Theme Toggle
                SwitchListTile(
                  secondary: Icon(
                    settingsProvider.isDarkMode
                        ? Icons.dark_mode
                        : Icons.light_mode,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text('Dark Mode'),
                  subtitle: Text(settingsProvider.isDarkMode
                      ? 'Dark theme enabled'
                      : 'Light theme enabled'),
                  value: settingsProvider.isDarkMode,
                  onChanged: (value) {
                    settingsProvider
                        .setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
                  },
                ),
                const Divider(height: 1),
                // Language Selector
                ListTile(
                  leading:
                      Icon(Icons.language, color: theme.colorScheme.primary),
                  title: const Text('Language'),
                  subtitle: Text(settingsProvider.locale.languageCode == 'km'
                      ? 'ភាសាខ្មែរ'
                      : 'English'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showLanguageDialog(context, settingsProvider),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Notifications Section
          _buildSectionHeader(theme, Icons.notifications, 'Notifications'),
          FutureBuilder<bool>(
            future: notificationService.areNotificationsEnabled(),
            builder: (context, snapshot) {
              final isEnabled = snapshot.data ?? false;

              return Card(
                child: SwitchListTile(
                  secondary: Icon(
                    isEnabled
                        ? Icons.notifications_active
                        : Icons.notifications_off,
                    color: isEnabled ? theme.colorScheme.primary : Colors.grey,
                  ),
                  title: const Text('Medication Reminders'),
                  subtitle: Text(
                    isEnabled
                        ? 'Notifications are enabled'
                        : 'Enable notifications to get reminded',
                  ),
                  value: isEnabled,
                  onChanged: (value) async {
                    if (value) {
                      // Show explanation dialog before requesting permission
                      final shouldRequest =
                          await _showPermissionDialog(context);
                      if (shouldRequest == true) {
                        final granted =
                            await notificationService.requestPermissions();
                        if (mounted) {
                          setState(() {}); // Refresh the UI
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                granted
                                    ? '✓ Notifications enabled successfully'
                                    : '✗ Notification permission denied',
                              ),
                              backgroundColor:
                                  granted ? Colors.green : Colors.red,
                            ),
                          );
                        }
                      }
                    } else {
                      // Show info that they need to disable in system settings
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'To disable notifications, please go to your device Settings',
                            ),
                            duration: Duration(seconds: 4),
                          ),
                        );
                      }
                    }
                  },
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // Feedback Section
          _buildSectionHeader(theme, Icons.feedback, 'Feedback'),
          Card(
            child: ListTile(
              leading:
                  Icon(Icons.rate_review, color: theme.colorScheme.primary),
              title: const Text('Send Feedback'),
              subtitle: const Text('Help us improve the app'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _sendFeedbackEmail(),
            ),
          ),

          const SizedBox(height: 24),

          // About Section
          _buildSectionHeader(theme, Icons.info, 'About'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.medical_services,
                      color: theme.colorScheme.primary),
                  title: const Text('DasTern Mini'),
                  subtitle: const Text('Your Medication Reminder'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.code, color: theme.colorScheme.primary),
                  title: const Text('Version'),
                  subtitle: const Text('1.0.0'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      Icon(Icons.description, color: theme.colorScheme.primary),
                  title: const Text('About'),
                  subtitle: const Text(
                      'DasTern Mini helps you never miss your medication doses with smart reminders.'),
                  isThreeLine: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(
      BuildContext context, SettingsProvider settingsProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Text('🇺🇸', style: TextStyle(fontSize: 24)),
              title: const Text('English'),
              trailing: settingsProvider.locale.languageCode == 'en'
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () {
                settingsProvider.setLocale(const Locale('en'));
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Text('🇰🇭', style: TextStyle(fontSize: 24)),
              title: const Text('ភាសាខ្មែរ (Khmer)'),
              trailing: settingsProvider.locale.languageCode == 'km'
                  ? const Icon(Icons.check, color: Colors.green)
                  : null,
              onTap: () {
                settingsProvider.setLocale(const Locale('km'));
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showPermissionDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.notifications_active,
            size: 48, color: Colors.blue),
        title: const Text('Enable Notifications?'),
        content: const Text(
          'DasTern Mini needs notification permission to remind you when it\'s time to take your medications.\n\n'
          'You won\'t miss any doses with timely reminders.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not Now'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Allow'),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
  }

  Future<void> _sendFeedbackEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'rayudev.choeng@gmail.com',
      query: _encodeQueryParameters({
        'subject': 'DasTern Mini App Feedback',
        'body':
            'Hello DasTern Mini Team,\n\nI would like to share my feedback:\n\n',
      }),
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Could not open email client. Please email rayudev.choeng@gmail.com'),
          ),
        );
      }
    }
  }

  String _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }
}
