import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';
import 'plant_painter.dart';

/// Opens the plant picker and returns the chosen index into
/// [PlantStyle.all], or null if it was dismissed.
Future<int?> showPlantPicker(BuildContext context, {required int selected}) {
  return showModalBottomSheet<int>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.82,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose your plant',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Each plant keeps its own glasses and streak.',
                  style: TextStyle(fontSize: 14, color: secondaryText),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.92,
                    children: [
                      for (var i = 0; i < PlantStyle.all.length; i++)
                        _PlantCard(
                          index: i,
                          selected: i == selected,
                          onTap: () => Navigator.of(context).pop(i),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// A full-grown, gently swaying plant in the given style.
PlantPose Function(double) showcaseScript(PlantStyle style) {
  return (t) {
    final swing = math.sin(t * 2 * math.pi);
    return PlantPose(
      style: style,
      stemLength: 106,
      leafScales: const [1, 1, 1, 1, 1, 1, 1, 1],
      droop: 0,
      colorWilt: 0,
      tilt: 2 * swing * math.pi / 180,
      sway: swing,
      flowerScale: 1,
      flowerRotation: 0,
      ambient: t,
    );
  };
}

class _PlantCard extends StatelessWidget {
  const _PlantCard({
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = PlantStyle.all[index];
    final reduce = MediaQuery.disableAnimationsOf(context);
    // Cards rise in one after another.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1 : 0, end: 1),
      duration: Duration(milliseconds: 450 + index * 110),
      builder: (context, value, child) {
        final t = seg(value, index * 0.12, 1);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - Curves.easeOutCubic.transform(t))),
            child: Transform.scale(
              scale: 0.9 + 0.1 * Curves.easeOutBack.transform(t),
              child: child,
            ),
          ),
        );
      },
      child: Material(
        color: selected ? const Color(0xFFF1F7FD) : const Color(0xFFF7F8FA),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? blue : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => Center(
                      child: ScriptedPlant(
                        script: showcaseScript(style),
                        duration: Duration(milliseconds: 6000 + index * 700),
                        width: math.min(
                          box.maxWidth,
                          box.maxHeight * 200 / 190,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      style.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.check_circle, size: 18, color: blue),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
