import 'package:material_ui/material_ui.dart';

import '../models/battery_snapshot.dart';
import '../theme/app_palette.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({
    super.key,
    required this.appInfo,
    required this.palette,
  });

  final AppInfo appInfo;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final features = const [
      (Icons.bolt_rounded, 'Charging Speed Detection'),
      (Icons.history_rounded, 'Detailed History'),
      (Icons.favorite_border_rounded, 'Battery Health Info'),
      (Icons.check_box_outlined, 'Minimal & Clean UI'),
    ];

    return EmeraldWaveBackground(
      palette: p,
      showBottomWave: false,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'About',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      color: p.pillBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: p.primary.withValues(alpha: 0.3),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: p.primary.withValues(alpha: p.isDark ? 0.22 : 0.14),
                          blurRadius: 24,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.bolt_rounded,
                      size: 48,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Battery Monitor',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: p.text,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Smart. Simple. Powerful.',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Track your battery in real-time, know your charging speed '
                    'and keep your device healthy.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  for (final f in features) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(f.$1, size: 22, color: p.primary),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              f.$2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Version',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          appInfo.versionName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: p.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Made with ❤',
                    style: TextStyle(fontSize: 12.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
