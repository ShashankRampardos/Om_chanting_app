import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const Color _bgCanvas = Color(0xFF0D1117);
  static const Color _surfaceCard = Color(0xFF161B22);
  static const Color _offWhite = Color(0xFFF5F2EB);
  static const Color _chantGold = Color(0xFFFFB01C);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgCanvas,
      appBar: AppBar(
        backgroundColor: _surfaceCard,
        foregroundColor: _offWhite,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: Colors.white12),
        ),
        iconTheme: const IconThemeData(color: _offWhite),
        title: const Text(
          'About & Privacy',
          style: TextStyle(color: _offWhite, fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _chantGold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _chantGold.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          FontAwesomeIcons.om,
                          color: _chantGold,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Om App',
                              style: TextStyle(
                                color: _offWhite,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Mindful Chanting & Silent Practice',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Om App is designed to help you deepen your meditation journey with distraction-free tools and long-term practice insights.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Features Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: const Column(
                children: [
                  _FeatureRow(
                    icon: FontAwesomeIcons.om,
                    iconColor: _chantGold,
                    title: 'Om Counter',
                    description:
                        'Count your chants with real-time voice detection, customizable targets, and a gentle completion alert.',
                  ),
                  Divider(color: Colors.white10, height: 22),
                  _FeatureRow(
                    icon: Icons.mic_none_rounded,
                    iconColor: Colors.greenAccent,
                    title: '100% Real-Time Offline Audio Processing',
                    description:
                        'Every live microphone stream is processed strictly in real time on your local device. Audio is never recorded, saved locally, or uploaded online.',
                  ),
                  Divider(color: Colors.white10, height: 22),
                  _FeatureRow(
                    icon: Icons.light_mode_rounded,
                    iconColor: Colors.cyanAccent,
                    title: 'Silent Meditation',
                    description:
                        'Dedicated countdown timer with calming alerts for focused silent practice.',
                  ),
                  Divider(color: Colors.white10, height: 22),
                  _FeatureRow(
                    icon: Icons.library_music_outlined,
                    iconColor: Colors.tealAccent,
                    title: 'Background Music',
                    description:
                        'Optional ambient soundscapes with independent volume control to accompany your session.',
                  ),
                  Divider(color: Colors.white10, height: 22),
                  _FeatureRow(
                    icon: Icons.insights_rounded,
                    iconColor: Colors.purpleAccent,
                    title: 'Practice Insights & Heatmaps',
                    description:
                        'Track streaks, yearly heatmaps, and session history across chanting and silent meditation.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Privacy Policy Card (Play Store Compliance)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: Colors.greenAccent,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Privacy Policy',
                        style: TextStyle(
                          color: _offWhite,
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Effective Date: December 2026',
                    style: TextStyle(color: Colors.white38, fontSize: 11.5),
                  ),
                  Divider(color: Colors.white10, height: 22),
                  _PolicySection(
                    heading: '1. Microphone & Real-Time Audio',
                    body:
                        'Om App requests microphone access solely to detect Om / Bhramari chanting vibrations in real time. All audio processing happens instantaneously in local device memory (offline). No voice or audio recording is ever saved to your device storage or transmitted to any server.',
                  ),
                  SizedBox(height: 12),
                  _PolicySection(
                    heading: '2. Practice Analytics & Account Data',
                    body:
                        'Only numerical session summaries (chant count, session duration, mode, and completion timestamp) are stored locally on your device and synced to your authenticated account so you can view your heatmaps and streaks across sessions.',
                  ),
                  SizedBox(height: 12),
                  _PolicySection(
                    heading: '3. Zero Third-Party Data Sharing',
                    body:
                        'We do not sell, rent, or share your personal details or meditation activity with third-party advertisers or data brokers.',
                  ),
                  SizedBox(height: 12),
                  _PolicySection(
                    heading: '4. Your Control & Data Deletion',
                    body:
                        'You can delete individual sessions anytime from Deep Analytics & History, or permanently delete your account and all synced cloud/local data directly from Settings → Delete Account. You can also erase local data anytime via your device\'s Settings → Apps → Om App → Storage → Clear Storage / Clear Data, or by uninstalling the app.',
                  ),
                  SizedBox(height: 12),
                  _PolicySection(
                    heading: '5. View Online Policy',
                    body:
                        'Read the latest version of our Privacy Policy & Account Deletion instructions online:',
                    linkUrl:
                        'https://shashankrampardos.github.io/om_app_privacy/',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Closing Note
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _chantGold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _chantGold.withValues(alpha: 0.25)),
              ),
              child: const Text(
                'Whether you chant Om or sit in silence, the app supports you in creating a consistent, mindful practice. 🙏',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _offWhite,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;

  const _FeatureRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          margin: const EdgeInsets.only(top: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFF5F2EB),
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PolicySection extends StatelessWidget {
  final String heading;
  final String body;
  final String? linkUrl;

  const _PolicySection({
    required this.heading,
    required this.body,
    this.linkUrl,
  });

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open the link')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            color: Color(0xFFF5F2EB),
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12.5,
            height: 1.45,
          ),
        ),
        if (linkUrl != null) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: () => _openUrl(context, linkUrl!),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                linkUrl!,
                style: const TextStyle(
                  color: Color(0xFFFFB01C),
                  fontSize: 12.5,
                  decoration: TextDecoration.underline,
                  decorationColor: Color(0xFFFFB01C),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
