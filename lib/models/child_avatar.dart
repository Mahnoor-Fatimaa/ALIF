import '../core/constants/alif_assets.dart';
import 'custom_avatar.dart';

/// The four ready-made avatars on the Child Profile picker (screen 15).
enum AvatarPreset {
  parrot('Parrot', AlifAssets.parrotExcited),
  bunny('Bunny', AlifAssets.avatarBunny),
  fox('Fox', AlifAssets.avatarFox),
  panda('Panda', AlifAssets.avatarPanda);

  const AvatarPreset(this.label, this.asset);

  final String label;
  final String asset;
}

/// A child's avatar: one of the presets, or a drawn custom avatar.
sealed class ChildAvatar {
  const ChildAvatar();

  /// New children start with the parrot: screen 11 has no avatar picker.
  static const ChildAvatar initial = PresetAvatar(AvatarPreset.parrot);

  /// Name shown in messages, e.g. "Saved! Sarah (Parrot avatar) updated."
  String get label;

  /// Firestore shape: `{type: preset, preset: parrot}` or
  /// `{type: custom, gender, hair, expression, clothes}`.
  Map<String, Object?> toMap();

  static ChildAvatar fromMap(Map<String, Object?>? map) {
    if (map == null) return initial;
    if (map['type'] == 'custom') return CustomAvatarChoice(CustomAvatar.fromMap(map));
    for (final p in AvatarPreset.values) {
      if (p.name == map['preset']) return PresetAvatar(p);
    }
    return initial;
  }
}

class PresetAvatar extends ChildAvatar {
  const PresetAvatar(this.preset);

  final AvatarPreset preset;

  @override
  String get label => preset.label;

  @override
  Map<String, Object?> toMap() => {'type': 'preset', 'preset': preset.name};

  @override
  bool operator ==(Object other) =>
      other is PresetAvatar && other.preset == preset;

  @override
  int get hashCode => preset.hashCode;
}

class CustomAvatarChoice extends ChildAvatar {
  const CustomAvatarChoice(this.avatar);

  final CustomAvatar avatar;

  @override
  String get label => 'Custom';

  @override
  Map<String, Object?> toMap() => {'type': 'custom', ...avatar.toMap()};

  @override
  bool operator ==(Object other) =>
      other is CustomAvatarChoice && other.avatar == avatar;

  @override
  int get hashCode => avatar.hashCode;
}
