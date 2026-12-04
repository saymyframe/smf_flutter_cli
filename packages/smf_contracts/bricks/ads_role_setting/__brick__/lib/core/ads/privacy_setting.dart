// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_ads.dart';

/// The entry of the settings screen that opens the privacy options of the
/// ads, through which the user changes what the consent form of the ads
/// asked. The settings screen shows it only while the consent framework of
/// the provider asks the app to offer them.
///
/// When the privacy options do not open, a snack bar says so.
class PrivacySetting extends StatelessWidget {
  /// Creates the setting.
  const PrivacySetting({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return ListTile(
      leading: const Icon(Icons.privacy_tip_outlined),
      // At a large text size the title wraps in the row between its words.
      title: _WholeWords({{{text_title}}}),
      trailing: Icon(Icons.chevron_right, color: muted),
      onTap: () async {
        // Read before the await, while the entry is surely on the screen.
        final failed = {{{text_failed}}};
        final messenger = ScaffoldMessenger.of(context);
        if (await appAds.showPrivacyOptions()) return;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failed)));
      },
    );
  }
}

/// Whether the settings screen shows [PrivacySetting]: only while the
/// consent framework of the provider of the ads asks the app to offer the
/// privacy options.
bool adsPrivacySettingShows() => appAds.privacyOptionsRequired.value;

/// A text that keeps its words whole: it breaks between its words and never
/// inside one. A space, a tab or a line break parts two words, and a
/// no-break space keeps the two words around it together as one.
///
/// It grows with the text size of the device. Where its longest word would
/// still not fit the width that the text has, as on a narrow phone with a
/// large text size, the text is as large as that word allows.
class _WholeWords extends StatelessWidget {
  const _WholeWords(this.text);

  /// The text.
  final String text;

  @override
  Widget build(BuildContext context) {
    // The style in which a Text paints: that of the text around it, and
    // bold for a user who asks for bold text.
    var style = DefaultTextStyle.of(context).style;
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth;
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: 1,
        );
        // The words of the text, between its white spaces, where a line may
        // break: every one but a no-break space, which keeps the words
        // around it together.
        final words = text.split(RegExp(r'[^\S\u00A0\u2007\u202F]+'));
        // How wide the longest word is in a font of [size].
        double widestAt(double size) {
          var widest = 0.0;
          for (final word in words) {
            painter
              ..text = TextSpan(
                text: word,
                style: style.copyWith(fontSize: size),
              )
              ..layout();
            if (painter.width > widest) widest = painter.width;
          }
          return widest;
        }

        // The size of a text of Flutter whose style gives none.
        var size = style.fontSize ?? 14;
        var widest = widestAt(size);
        // In a few steps: the text size of a device may grow a small font
        // by more than a large one.
        for (var step = 0; step < 4 && widest > room && room > 0; step++) {
          // A little smaller than the width allows, so that the rounding of
          // the layout breaks no word.
          size *= room / widest * 0.98;
          widest = widestAt(size);
        }
        painter.dispose();
        return Text(
          text,
          style: style.copyWith(fontSize: size),
          textScaler: scaler,
        );
      },
    );
  }
}
