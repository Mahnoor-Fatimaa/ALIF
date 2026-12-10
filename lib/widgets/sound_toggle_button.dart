import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../core/theme/alif_colors.dart';
import '../services/audio_service.dart';
import 'yellow_header.dart';

/// Mute switch for parrot chirps and the spoken greeting.
///
/// Styled as the 40px round header button so it can sit in the empty
/// 40px slot that Stitch leaves on the left of the Kids Home header. The
/// choice is saved on the device.
class SoundToggleButton extends StatelessWidget {
  const SoundToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = AudioScope.of(context);
    final on = audio.soundOn;
    return RoundIconButton(
      icon: on ? Symbols.volume_up : Symbols.volume_off,
      iconColor: AlifColors.primary,
      semanticLabel: on ? 'Mute sounds' : 'Turn sounds on',
      onPressed: audio.toggleSound,
    );
  }
}
