import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';
import 'living_background.dart';
import 'motion_hub.dart';
import 'plant_painter.dart';

/// What the picker returns: the chosen index into [PlantStyle.all] and
/// where its card was on screen, so the plant can fly home from there.
typedef PickedPlant = ({int index, Rect from});

/// Opens the plant picker. Returns null if it was dismissed.
Future<PickedPlant?> showPlantPicker(
  BuildContext context, {
  required int selected,
}) {
  return showModalBottomSheet<PickedPlant>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      return SheetBackdrop(
        child: SafeArea(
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
                    'Your garden',
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Pick a plant. Each keeps its own glasses and streak.',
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
                            onPick: (from) =>
                                Navigator.of(context)
                                    .pop((index: i, from: from)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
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
    required this.onPick,
  });

  final int index;
  final bool selected;
  final ValueChanged<Rect> onPick;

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
        color: Colors.white.withValues(alpha: selected ? 0.92 : 0.7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: selected ? blue : Colors.white, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            final box = context.findRenderObject()! as RenderBox;
            onPick(box.localToGlobal(Offset.zero) & box.size);
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => Center(
                      child: _Parallax(
                        // Rows further down the shelf sit further back.
                        depth: 1 - (index ~/ 2) * 0.16,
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
                ),
                // The glass shelf the pot stands on.
                Container(
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFFFFF), Color(0xFFBFDDF7)],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33378ADD),
                        blurRadius: 8,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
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

/// Gives its child depth: it turns and slides a little as the phone tilts
/// or a finger moves across the screen, more for things nearer the front.
class _Parallax extends StatelessWidget {
  const _Parallax({required this.depth, required this.child});

  final double depth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final width = MediaQuery.sizeOf(context).width;
    return AnimatedBuilder(
      animation: Listenable.merge([MotionHub.tilt, MotionHub.finger]),
      child: child,
      builder: (context, child) {
        final finger = MotionHub.finger.value;
        final drag = finger == null ? 0.0 : (finger.dx / width - 0.5) * 1.6;
        final lean = (MotionHub.tilt.value + drag).clamp(-1.0, 1.0);
        return TweenAnimationBuilder<double>(
          tween: Tween(end: lean),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          child: child,
          builder: (context, value, child) => Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0018)
              ..rotateY(-value * 0.45 * depth)
              ..translateByDouble(value * 12 * depth, 0, 0, 1),
            child: child,
          ),
        );
      },
    );
  }
}
