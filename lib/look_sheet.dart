import 'package:flutter/material.dart';

import 'common.dart';
import 'living_background.dart';
import 'motion_hub.dart';

/// Opens the "Look & feel" sheet: theme, sound and motion. Returns the
/// theme that was picked, or null if only the switches were used.
Future<AppLook?> showLookSheet(
  BuildContext context, {
  required AppLook look,
  required bool sound,
  required bool motion,
  required VoidCallback onToggleSound,
  required VoidCallback onToggleMotion,
}) {
  return showModalBottomSheet<AppLook>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => SheetBackdrop(
      child: _LookSheet(
        look: look,
        sound: sound,
        motion: motion,
        onToggleSound: onToggleSound,
        onToggleMotion: onToggleMotion,
      ),
    ),
  );
}

class _LookSheet extends StatefulWidget {
  const _LookSheet({
    required this.look,
    required this.sound,
    required this.motion,
    required this.onToggleSound,
    required this.onToggleMotion,
  });

  final AppLook look;
  final bool sound;
  final bool motion;
  final VoidCallback onToggleSound;
  final VoidCallback onToggleMotion;

  @override
  State<_LookSheet> createState() => _LookSheetState();
}

class _LookSheetState extends State<_LookSheet> {
  late bool _sound = widget.sound;
  late bool _motion = widget.motion;

  static const _swatches = {
    AppLook.sky: [Color(0xFFDDEEFF), Color(0xFFFFFFFF), Color(0xFF6DB4F5)],
    AppLook.neon: [Color(0xFF07061A), Color(0xFF2A1152), Color(0xFF22E1FF)],
    AppLook.paper: [Color(0xFFF8F3E8), Color(0xFFEFE7D6), Color(0xFF8FA9C2)],
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Look & feel',
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final look in AppLook.values) ...[
                  if (look != AppLook.values.first) const SizedBox(width: 10),
                  Expanded(child: _themeCard(look)),
                ],
              ],
            ),
            const SizedBox(height: 14),
            _switchRow(
              icon: _sound ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              label: 'Sound effects',
              value: _sound,
              onChanged: () {
                setState(() => _sound = !_sound);
                widget.onToggleSound();
              },
            ),
            const SizedBox(height: 8),
            _switchRow(
              icon: _motion
                  ? Icons.animation_rounded
                  : Icons.motion_photos_off_outlined,
              label: 'Full motion',
              value: _motion,
              onChanged: () {
                setState(() => _motion = !_motion);
                widget.onToggleMotion();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeCard(AppLook look) {
    final colours = _swatches[look]!;
    final selected = look == widget.look;
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(look),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 96,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? blue : Colors.white,
            width: selected ? 2.5 : 1.5,
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colours[0], colours[1]],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F378ADD),
              blurRadius: 12,
              offset: Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // A strip of this theme's water along the bottom.
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(height: 26, color: colours[2]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      look.label,
                      style: TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: look == AppLook.neon
                            ? Colors.white
                            : primaryText,
                      ),
                    ),
                  ),
                  if (selected)
                    const Icon(Icons.check_circle, size: 18, color: blue),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _switchRow({
    required IconData icon,
    required String label,
    required bool value,
    required VoidCallback onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: blue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: blue,
            onChanged: (_) => onChanged(),
          ),
        ],
      ),
    );
  }
}
