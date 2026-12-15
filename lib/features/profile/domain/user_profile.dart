import 'package:material_ui/material_ui.dart';

@immutable
class UserProfile {
  const UserProfile({required this.name, required this.avatarColor});

  static const int maxNameLength = 40;

  final String name;
  final Color avatarColor;

  /// Up to two initials for the avatar, e.g. "Nur Aisyah" -> "NA".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final second = parts.length > 1 ? parts[1].characters.first : '';
    return (first + second).toUpperCase();
  }

  /// First word of the name, used in greetings.
  String get firstName => name.trim().split(RegExp(r'\s+')).first;
}
