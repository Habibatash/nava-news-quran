import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../l10n/nava_strings.dart';
import '../widgets/empty_state.dart';

class QuranScreen extends StatelessWidget {
  const QuranScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = NavaStrings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.get('quran_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppTheme.deepNavy, AppTheme.purple, Color(0xFF155D78)],
              ),
            ),
            child: Column(
              children: [
                const Icon(Icons.menu_book_rounded, color: AppTheme.cyan, size: 34),
                const SizedBox(height: 13),
                const Text(
                  'الْقُرْآنُ الْكَرِيمُ',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  strings.get('quran_subtitle'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFDCE8FF), fontSize: 13),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_rounded, color: AppTheme.cyan, size: 15),
                      const SizedBox(width: 7),
                      Text(
                        strings.get('online_only'),
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          EmptyState(
            icon: Icons.verified_outlined,
            title: strings.get('quran_pending_title'),
            message: strings.get('quran_pending_body'),
          ),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.get('quran_accuracy_note'),
                    style: const TextStyle(height: 1.55),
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
