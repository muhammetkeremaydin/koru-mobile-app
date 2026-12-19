import 'package:flutter/material.dart';

import '../../../app/watch/watch_bridge.dart';
import '../../../core/format/dates.dart';
import '../../../core/theme/koru_colors.dart';

/// "Apple Watch" in the account menu: whether the watch gets the data and
/// what to do if it does not. Never says "sent" when nothing was sent.
class WatchStatusSheet extends StatelessWidget {
  const WatchStatusSheet({super.key, required this.watch});

  final WatchBridge watch;

  static (IconData, String, String) describe(WatchState state) =>
      switch (state) {
        WatchState.reachable => (
            Icons.watch,
            'Saat bağlı',
            'Koru saatte açık; değişiklikler hemen gidiyor.',
          ),
        WatchState.installed => (
            Icons.watch_outlined,
            'Saatte yüklü',
            'Saatteki uygulama kapalıyken de son durum arka planda gider.',
          ),
        WatchState.notInstalled => (
            Icons.download_outlined,
            'Koru saatte yüklü değil',
            'iPhone\'daki Watch uygulamasından Koru\'yu saate yükle.',
          ),
        WatchState.noWatch => (
            Icons.watch_off_outlined,
            'Eşleşmiş saat yok',
            'Bu iPhone\'a bir Apple Watch bağlı değil.',
          ),
        WatchState.unknown => (
            Icons.help_outline,
            'Saat durumu bilinmiyor',
            'Saat bağlantısı başlatılamadı.',
          ),
      };

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: watch,
      builder: (context, _) {
        final (icon, title, description) = describe(watch.state);
        final sent = watch.lastSent;
        final canSend = watch.state == WatchState.reachable ||
            watch.state == WatchState.installed;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Apple Watch', style: text.titleLarge),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 32, color: c.primary),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: text.titleMedium),
                          Text(description, style: text.bodyMedium),
                          if (sent != null)
                            Text(
                              'Son gönderim ${formatTime(sent)}',
                              style: text.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: canSend
                      ? watch.publish
                      : () => watch.refreshStatus(),
                  icon: Icon(canSend ? Icons.sync : Icons.refresh),
                  label: Text(canSend ? 'Şimdi gönder' : 'Tekrar kontrol et'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
