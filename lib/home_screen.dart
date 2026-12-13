import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'congrats_dialog.dart';
import 'living_background.dart';
import 'look_sheet.dart';
import 'motion_hub.dart';
import 'plant_painter.dart';
import 'plant_picker.dart';
import 'sfx.dart';
import 'stats_sheet.dart';
import 'storage.dart';
import 'water_state.dart';

const _blue = Color(0xFF378ADD);
const _primaryText = Color(0xFF1F1F1F);
const _secondaryText = Color(0xFF6B6B6B);
const _badgeBackground = Color(0xFFFAEEDA);
const _badgeText = Color(0xFF633806);

const _dropMs = 400;
const _rippleAtMs = 350;
const _commitAtMs = 380;

const _degrees = math.pi / 180;

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.storage,
    this.clock,
    this.demo = false,
  });

  /// Waters the plant by itself every few seconds, for recording a demo.
  final bool demo;

  final Storage storage;

  /// Overrides the current time, for tests.
  final DateTime Function()? clock;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late WaterState _state;
  late int _plant = widget.storage.plantIndex % PlantStyle.all.length;

  PlantStyle get _style => PlantStyle.all[_plant];
  String get _name => _style.name;
  late DateTime _today;

  /// True from a tap until the state updates (drop falling, or reviving).
  bool _busy = false;
  bool _reduceMotion = false;

  late final AnimationController _sway = _controller(3500);
  late final AnimationController _drop = _controller(_dropMs);
  late final AnimationController _ripple = _controller(600);
  late final AnimationController _leaf = _controller(550);
  late final AnimationController _stem = _controller(500);
  late final AnimationController _pop = _controller(500);
  late final AnimationController _flower = _controller(1400);
  late final AnimationController _burst = _controller(900);
  late final AnimationController _wilt = _controller(1000);

  /// The watering can: swing over (300 ms), pour, swing back.
  late final AnimationController _can = _controller(1100);

  /// Shows the can while a glass can be logged, hides it after the bloom.
  late final AnimationController _canShow = _controller(350);
  bool _pourFired = true;
  static const _pourAt = 0.27;
  static const _pourEnd = 0.68;

  /// Squash-and-stretch bounce and leaf shiver after a new leaf pops.
  late final AnimationController _grow = _controller(900);

  /// Plays once on open: header, text, droplets and button arrive in turn.
  late final AnimationController _intro = _controller(1000);

  /// Full-screen petal rain and droplet wave on the bloom.
  late final AnimationController _confetti = _controller(2600);

  /// Slow looping clock for the floating motes.
  late final AnimationController _ambient = _controller(14000);

  /// How far the plant is bent by a finger, in degrees. On release a
  /// damped spring carries it back upright, keeping the finger's velocity.
  late final AnimationController _bend = AnimationController.unbounded(
    vsync: this,
  );
  static const _bendSpring = SpringDescription(
    mass: 1,
    stiffness: 130,
    damping: 6.5,
  );
  static const _maxBend = 24.0;

  /// A tapped leaf flicks and sheds a bead of water.
  late final AnimationController _flick = _controller(900);
  int? _flickLeaf;

  /// The plant picked in the sheet flies from its card into the pot.
  late final AnimationController _flight = _controller(620);
  Rect? _flightFrom;
  Rect? _flightTo;
  int _flightPlant = 0;
  final GlobalKey _plantKey = GlobalKey();

  /// The streak badge pulses when the streak grows.
  late final AnimationController _badgePulse = _controller(700);

  /// The theme, and the one it is replacing while the new colours spread.
  late AppLook _look =
      AppLook.values[widget.storage.look % AppLook.values.length];
  late AppLook _lookFrom = _look;
  late final AnimationController _reveal = _controller(900);
  Offset _revealAt = Offset.zero;

  /// Where the flower is looking; it follows a finger on the screen.
  final ValueNotifier<Offset> _gaze = ValueNotifier(Offset.zero);
  late final AnimationController _gazeBack = _controller(450);
  Offset _gazeFrom = Offset.zero;

  /// A blob of water travels from the pot to the droplet it fills.
  late final AnimationController _goo = _controller(620);
  Offset _gooFrom = Offset.zero;
  Offset _gooTo = Offset.zero;
  int _gooIndex = -1;
  final GlobalKey _dropsKey = GlobalKey();

  late final Sfx _sfx = Sfx(muted: widget.storage.muted);

  /// Quick squash while a finger is down on the plant.
  late final AnimationController _press = _controller(110);

  late final Listenable _plantRepaint = Listenable.merge([
    _flick,
    MotionHub.tilt,
    _gaze,
    _bend,
    _sway,
    _drop,
    _ripple,
    _leaf,
    _stem,
    _flower,
    _burst,
    _wilt,
    _grow,
    _ambient,
    _can,
    _canShow,
  ]);

  /// Droplet icon: up to 1.15 with overshoot in 300 ms, then settles to 1.
  static final _popScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.15,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 300,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.15,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 200,
    ),
  ]);

  // Leaves and stem animate from wherever they are to a new target.
  List<double> _leafFrom = List.filled(WaterState.goal, 0);
  List<double> _leafTo = List.filled(WaterState.goal, 0);
  Curve _leafCurve = Curves.easeOutBack;

  /// Delay between successive leaves, as a fraction of the leaf animation.
  double _leafStagger = 0;
  double _stemFrom = 12;
  double _stemTo = 12;

  bool _rippleFired = true;
  bool _commitFired = true;
  bool _burstFired = true;

  AnimationController _controller(int ms) => AnimationController(
    vsync: this,
    duration: Duration(milliseconds: ms),
  );

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sway.value = 0.5; // upright
    _pop.value = 1;
    _drop.addListener(_onDropTick);
    _flower.addListener(_onFlowerTick);

    _can.addListener(_onCanTick);
    MotionHub.startTilt();
    if (widget.demo) _runDemo();
    MotionHub.finger.addListener(_onFinger);
    _gazeBack.addListener(() {
      _gaze.value = Offset.lerp(
        _gazeFrom,
        Offset.zero,
        Curves.easeOutBack.transform(_gazeBack.value),
      )!;
    });

    _today = _now();
    _loadPlant();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reduceMotion ? _intro.value = 1 : _intro.forward();
      _presentPlant();
    });
  }

  Future<void> _runDemo() async {
    await Future<void>.delayed(const Duration(milliseconds: 3500));
    while (mounted && _state.canLog) {
      _onTap();
      await Future<void>.delayed(const Duration(milliseconds: 2400));
    }
  }

  /// The open flower turns towards wherever a finger rests on the screen.
  void _onFinger() {
    final finger = MotionHub.finger.value;
    if (finger == null) {
      if (_gaze.value == Offset.zero) return;
      _gazeFrom = _gaze.value;
      _gazeBack.forward(from: 0);
      return;
    }
    final box = _plantKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !_state.bloomed || _reduceMotion) return;
    _gazeBack.stop();
    final flower = box.localToGlobal(
      Offset(box.size.width / 2, box.size.height * 0.2),
    );
    final d = (finger - flower) / 150;
    _gaze.value = d.distance > 1 ? d / d.distance : d;
  }

  /// What was saved for the current plant, before the day rollover.
  late WaterState _stored;

  /// Loads the current plant's own glasses and streak.
  void _loadPlant() {
    _stored = widget.storage.load(_plant);
    _state = _stored.onOpen(_now());
    if (_state != _stored) widget.storage.save(_state, _plant);
    // Start from the pot (or, if it will wilt, from how it was left).
    _snapPlantTo(_state.wilted ? _stored : const WaterState());
    _burst.value = 0;
    _confetti.value = 0;
    _can.value = 0;
  }

  /// Animates the freshly loaded plant in: it grows, or wilts on screen.
  void _presentPlant() {
    if (_state.wilted) {
      _playWilt();
    } else if (_reduceMotion) {
      _snapPlantTo(_state);
    } else {
      _growIn();
    }
    _updateSway();
  }

  /// The plant grows up from an empty pot to today's count.
  void _growIn() {
    _flower.value = 0;
    if (_state.glasses == 0) return;
    _animatePlantTo(
      _state,
      leafMs: 500 + 110 * _state.glasses,
      leafCurve: Curves.easeOutBack,
      stagger: 0.09,
      stemMs: 300 + 90 * _state.glasses,
    );
    if (_state.bloomed) {
      Future.delayed(Duration(milliseconds: 200 + 90 * _state.glasses), () {
        if (mounted && _state.bloomed) _flower.forward(from: 0);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyMotionPreference();
  }

  /// Motion is calm if the system asks for reduced motion or the user
  /// switched it off with the header button.
  void _applyMotionPreference() {
    _reduceMotion =
        MediaQuery.disableAnimationsOf(context) || widget.storage.calmMotion;
    if (_reduceMotion) {
      _bend.value = 0;
      _confetti.value = 0;
    }
    _updateSway();
  }

  void _toggleSound() {
    final muted = !widget.storage.muted;
    widget.storage.setMuted(muted);
    setState(() => _sfx.muted = muted);
    HapticFeedback.selectionClick();
    _sfx.play('pop');
  }

  /// A tap on a leaf flicks it; a tap anywhere else waters the plant.
  void _onPlantTapUp(TapUpDetails d) {
    _press.reverse();
    final size = _plantKey.currentContext?.size;
    final leaf = size == null || _state.wilted || _reduceMotion
        ? null
        : PlantPainter.leafAt(d.localPosition, size, _pose());
    if (leaf == null) {
      _onTap();
      return;
    }
    _flickLeaf = leaf;
    _flick.forward(from: 0);
    HapticFeedback.selectionClick();
    _sfx.play('drip', volume: 0.6);
  }

  void _toggleMotion() {
    final calm = !widget.storage.calmMotion;
    widget.storage.setCalmMotion(calm);
    HapticFeedback.selectionClick();
    setState(_applyMotionPreference);
  }

  // ---- Touching the plant --------------------------------------------------

  void _onBendUpdate(DragUpdateDetails d) {
    if (_reduceMotion || _state.wilted) return;
    // Rubber-band: the further it is bent, the less it follows the finger.
    final resist = 1 - (_bend.value.abs() / _maxBend).clamp(0.0, 1.0) * 0.75;
    _bend.value = (_bend.value + d.delta.dx * 0.3 * resist).clamp(
      -_maxBend,
      _maxBend,
    );
  }

  void _onBendEnd(DragEndDetails d) {
    if (_bend.value == 0) return;
    final velocity = d.velocity.pixelsPerSecond.dx * 0.3;
    _bend.animateWith(SpringSimulation(_bendSpring, _bend.value, 0, velocity));
    HapticFeedback.lightImpact();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      MotionHub.resume();
      _syncDay();
      _updateSway();
    } else if (state == AppLifecycleState.paused) {
      // Nothing needs to move (or drain the battery) in the background.
      MotionHub.pause();
      _sway.stop();
      _ambient.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    MotionHub.finger.removeListener(_onFinger);
    _gaze.dispose();
    _sfx.dispose();
    for (final c in [
      _reveal,
      _gazeBack,
      _goo,
      _flick,
      _flight,
      _badgePulse,
      _bend,
      _press,
      _sway,
      _drop,
      _ripple,
      _leaf,
      _stem,
      _pop,
      _flower,
      _burst,
      _wilt,
      _grow,
      _ambient,
      _intro,
      _confetti,
      _can,
      _canShow,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---- Plant visuals -------------------------------------------------------

  static double _stemTarget(WaterState s) {
    final n = s.visibleLeaves;
    return n == 0 ? 12 : n * 12 + 10;
  }

  static List<double> _leafTargets(WaterState s) => [
    for (var i = 0; i < WaterState.goal; i++) i < s.visibleLeaves ? 1.0 : 0.0,
  ];

  double _leafScale(int i) {
    final span = 1 - _leafStagger * (WaterState.goal - 1);
    final t = ((_leaf.value - i * _leafStagger) / span).clamp(0.0, 1.0);
    return lerpDouble(_leafFrom[i], _leafTo[i], _leafCurve.transform(t))!;
  }

  double get _stemLength =>
      lerpDouble(_stemFrom, _stemTo, Curves.easeOut.transform(_stem.value))!;

  void _snapPlantTo(WaterState s) {
    _leafFrom = _leafTo = _leafTargets(s);
    _leaf.value = 1;
    _stemFrom = _stemTo = _stemTarget(s);
    _stem.value = 1;
    _flower.value = s.bloomed ? 1 : 0;
    _wilt.value = s.wilted ? 1 : 0;
  }

  void _animatePlantTo(
    WaterState s, {
    required int leafMs,
    Curve? leafCurve,
    double stagger = 0,
    int stemMs = 500,
  }) {
    _leafFrom = [for (var i = 0; i < WaterState.goal; i++) _leafScale(i)];
    _leafTo = _leafTargets(s);
    _leafCurve = leafCurve ?? Curves.easeInOut;
    _leafStagger = stagger;
    _leaf.duration = Duration(milliseconds: leafMs);
    _leaf.forward(from: 0);

    _stemFrom = _stemLength;
    _stemTo = _stemTarget(s);
    _stem.duration = Duration(milliseconds: stemMs);
    _stem.forward(from: 0);

    if (!s.bloomed && _flower.value > 0) {
      _flower.animateBack(0, duration: const Duration(milliseconds: 300));
    }
  }

  void _updateSway() {
    final shouldRun = !_reduceMotion && !_state.wilted;
    if (shouldRun) {
      if (!_sway.isAnimating) _sway.repeat(reverse: true);
    } else {
      _sway.stop();
      if (_reduceMotion) _sway.value = 0.5;
    }
    _state.canLog ? _canShow.forward() : _canShow.reverse();
    if (_reduceMotion) {
      _ambient.stop();
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  void _playWilt() {
    _animatePlantTo(_state, leafMs: 800);
    _wilt.forward();
    _updateSway();
  }

  PlantPose _pose() {
    final wilt = const MildOvershoot().transform(_wilt.value);
    final swing =
        lerpDouble(-1, 1, Curves.easeInOut.transform(_sway.value))! *
        (1 - wilt.clamp(0.0, 1.0));
    final sway = 2 * swing;
    // While it opens, the bud swells first and the petals follow one by
    // one; closing (undo) is a plain shrink.
    final blooming = _flower.status == AnimationStatus.forward;
    final flower = Curves.easeOutBack.transform(
      blooming ? seg(_flower.value, 0, 0.3) : _flower.value,
    );
    return PlantPose(
      style: _style,
      stemLength: _stemLength,
      leafScales: [for (var i = 0; i < WaterState.goal; i++) _leafScale(i)],
      droop: wilt,
      colorWilt: const Interval(
        0,
        0.8,
        curve: Curves.easeOut,
      ).transform(_wilt.value),
      tilt:
          (sway +
              16 * wilt +
              _bend.value +
              (_reduceMotion ? 0 : 5 * MotionHub.tilt.value)) *
          _degrees,
      flowerScale: flower,
      flowerRotation: -120 * (1 - flower) * _degrees,
      bloom: blooming ? _flower.value : null,
      flickLeaf: _flickLeaf,
      flick: _progress(_flick),
      visitors: !_reduceMotion && !_state.wilted,
      gaze: _state.bloomed && !_reduceMotion ? _gaze.value : Offset.zero,
      halo: _look == AppLook.neon ? const Color(0x3822E1FF) : null,
      dew: _look == AppLook.sky && !_state.wilted && _hour >= 5 && _hour < 9,
      drop: _progress(_drop),
      ripple: _progress(_ripple),
      burst: _progress(_burst),
      sway: swing + _bend.value / 10,
      grow: _progress(_grow),
      ambient: _reduceMotion ? null : _ambient.value,
      canScale: Curves.easeOutBack.transform(_canShow.value),
      canPour: _can.value,
      canHint: _state.glasses == 0 && !_busy,
    );
  }

  double get _hour {
    final now = _now();
    return now.hour + now.minute / 60;
  }

  static double? _progress(AnimationController c) =>
      c.value > 0 && c.value < 1 ? c.value : null;

  // ---- Rules and tap sequence ----------------------------------------------

  /// Day rollover check. Returns true if the state changed.
  bool _syncDay() {
    final now = _now();
    final next = _state.onOpen(now);
    final changed = next != _state;
    if (!changed && WaterState.dateOnly(now) == WaterState.dateOnly(_today)) {
      return false;
    }
    setState(() {
      _today = now;
      _state = next;
    });
    if (!changed) return false;
    widget.storage.save(next, _plant);
    if (next.wilted) {
      _playWilt();
    } else {
      _animatePlantTo(next, leafMs: 500);
      _updateSway();
    }
    return true;
  }

  Future<void> _onTap() async {
    if (_busy) return;
    if (_syncDay() && _state.wilted) return; // let the wilt play first
    if (!_state.canLog) return;
    _busy = true;
    if (_state.wilted) {
      // Revive: reverse the wilt, then the normal tap sequence.
      if (!_reduceMotion && !_sway.isAnimating) _sway.repeat(reverse: true);
      _animatePlantTo(const WaterState(), leafMs: 800);
      await _wilt.reverse();
      if (!mounted) return;
    }
    // The can swings over the plant; the drop leaves once it has tipped.
    // If it is still out from the last glass, carry on from where it is.
    final v = _can.value;
    final from = v >= 1 || v <= 0
        ? 0.0
        : v <= _pourEnd
        ? math.min(v, _pourAt)
        : _pourAt * (1 - seg(v, _pourEnd, 1));
    _pourFired = false;
    _can.forward(from: from);
  }

  void _onCanTick() {
    if (_pourFired || _can.value < _pourAt) return;
    _pourFired = true;
    _sfx.play('pour', volume: 0.7);
    _rippleFired = false;
    _commitFired = false;
    _drop.forward(from: 0);
  }

  void _onDropTick() {
    final ms = _drop.value * _dropMs;
    if (!_rippleFired && ms >= _rippleAtMs) {
      _rippleFired = true;
      _ripple.forward(from: 0);
    }
    if (!_commitFired && ms >= _commitAtMs) {
      _commitFired = true;
      _commit();
    }
  }

  /// t = 380 ms: the state updates and the plant grows.
  void _commit() {
    final now = _now();
    final previous = _state;
    final next = previous.logGlass(now);
    setState(() {
      _state = next;
      _today = now;
    });
    widget.storage.save(next, _plant);
    if (next != previous) {
      widget.storage.recordDay(next, now, 1);
    }

    _animatePlantTo(next, leafMs: 550, leafCurve: Curves.easeOutBack);
    if (next.glasses > previous.glasses && !_reduceMotion && _startGoo(next)) {
      _goo.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        setState(() => _gooIndex = -1);
        _pop.forward(from: 0);
      });
    } else {
      _pop.forward(from: 0);
    }
    if (!_reduceMotion) _grow.forward(from: 0);
    HapticFeedback.lightImpact();
    _sfx.play('pop', volume: 0.8);
    if (next.streak > previous.streak) {
      _badgePulse.forward(from: 0);
      // A week and a month of days in a row get their own little party.
      if (next.streak == 7 || next.streak == 30) _milestone();
    }
    if (next.bloomed && !previous.bloomed) {
      _burstFired = false;
      _flower.forward(from: 0);
      _bloomHaptics();
      _celebrate();
    }
    _busy = false;
    _updateSway();
  }

  // ---- Undo, plant tap, stats ----------------------------------------------

  /// Works out where the water blob starts (the soil) and ends (the
  /// droplet it fills). Returns false if the layout is not ready.
  bool _startGoo(WaterState next) {
    final plant = _plantKey.currentContext?.findRenderObject() as RenderBox?;
    final drops = _dropsKey.currentContext?.findRenderObject() as RenderBox?;
    if (plant == null || drops == null || !plant.hasSize || !drops.hasSize) {
      return false;
    }
    final index = next.glasses - 1;
    const slot = 32.0; // 26 px droplet + 3 px either side
    _gooFrom = plant.localToGlobal(
      Offset(plant.size.width / 2, plant.size.height * 150 / 190),
    );
    _gooTo = drops.localToGlobal(
      Offset(
        (drops.size.width - slot * WaterState.goal) / 2 + slot * (index + 0.5),
        drops.size.height / 2,
      ),
    );
    _gooIndex = index;
    return true;
  }

  /// Replays today's growth from an empty pot, like a time-lapse.
  void _replay() {
    if (_busy || !_state.bloomed) return;
    HapticFeedback.selectionClick();
    _burst.value = 0;
    _confetti.value = 0;
    _snapPlantTo(const WaterState());
    _animatePlantTo(
      _state,
      leafMs: 2600,
      leafCurve: Curves.easeOutBack,
      stagger: 0.1,
      stemMs: 2400,
    );
    _flower.value = 0;
    Future<void>.delayed(const Duration(milliseconds: 2300), () {
      if (!mounted || !_state.bloomed) return;
      _burstFired = false;
      _flower.forward(from: 0);
    });
  }

  Future<void> _openLook() async {
    final picked = await showLookSheet(
      context,
      look: _look,
      sound: !widget.storage.muted,
      motion: !widget.storage.calmMotion,
      onToggleSound: _toggleSound,
      onToggleMotion: _toggleMotion,
    );
    if (picked == null || picked == _look || !mounted) return;
    widget.storage.setLook(picked.index);
    HapticFeedback.mediumImpact();
    final size = MediaQuery.sizeOf(context);
    setState(() {
      _lookFrom = _look;
      _look = picked;
      // The new colours spread out from the button that opened the sheet.
      _revealAt = Offset(size.width - 150, 70);
    });
    _reduceMotion ? _reveal.value = 1 : _reveal.forward(from: 0);
  }

  /// A rising run of taps while the petals open, ending on the burst.
  Future<void> _bloomHaptics() async {
    const gaps = [0, 170, 150, 130, 110, 90, 80];
    for (var i = 0; i < gaps.length; i++) {
      await Future<void>.delayed(Duration(milliseconds: gaps[i]));
      if (!mounted || !_state.bloomed) return;
      i < 3
          ? HapticFeedback.selectionClick()
          : i < 6
          ? HapticFeedback.lightImpact()
          : HapticFeedback.heavyImpact();
    }
  }

  Future<void> _milestone() async {
    if (!_reduceMotion) _confetti.forward(from: 0);
    _sfx.play('chime', volume: 0.8);
    for (var i = 0; i < 3; i++) {
      HapticFeedback.mediumImpact();
      await Future<void>.delayed(const Duration(milliseconds: 240));
      if (!mounted) return;
      _badgePulse.forward(from: 0);
    }
  }

  /// Once the bloom and burst have played, the congratulations card pops up.
  Future<void> _celebrate() async {
    await Future<void>.delayed(const Duration(milliseconds: 2300));
    if (!mounted || !_state.bloomed) return;
    final another = await showCongrats(
      context,
      style: _style,
      streak: _state.streak,
    );
    if (another && mounted) _choosePlant();
  }

  /// Undo stays available all day: each tap takes back one glass.
  bool get _canUndo => _state.canUndo(_now());

  void _undo() {
    if (_busy || !_canUndo) return;
    final now = _now();
    final previous = _state.undoGlass(now);
    setState(() => _state = previous);
    widget.storage.save(previous, _plant);
    widget.storage.recordDay(previous, now, -1);
    _confetti.value = 0;
    _burst.value = 0;
    _animatePlantTo(previous, leafMs: 320);
    _updateSway(); // brings the watering can back after a bloom
    _sfx.play('undo', volume: 0.7);
    // A soft double tap.
    HapticFeedback.lightImpact();
    Future<void>.delayed(
      const Duration(milliseconds: 90),
      HapticFeedback.lightImpact,
    );
  }

  Future<void> _choosePlant() async {
    final picked = await showPlantPicker(context, selected: _plant);
    if (picked == null || picked.index == _plant || !mounted || _busy) return;
    widget.storage.setPlantIndex(picked.index);
    HapticFeedback.selectionClick();

    // The chosen plant flies from its card to where the plant stands.
    final box = _plantKey.currentContext?.findRenderObject() as RenderBox?;
    if (!_reduceMotion && box != null && box.hasSize) {
      setState(() {
        _flightPlant = picked.index;
        _flightFrom = picked.from;
        _flightTo = box.localToGlobal(Offset.zero) & box.size;
      });
      await _flight.forward(from: 0);
      if (!mounted) return;
    }

    // Each plant has its own drops: load this one's.
    setState(() {
      _flightFrom = null;
      _plant = picked.index;
      _loadPlant();
    });
    if (_flightTo != null && !_state.wilted) {
      // It landed fully grown: settle with a bounce instead of regrowing.
      _flightTo = null;
      _snapPlantTo(_state);
      _grow.forward(from: 0);
      _sfx.play('pop', volume: 0.7);
      _updateSway();
    } else {
      _flightTo = null;
      _presentPlant();
    }
  }

  /// The plant in mid-flight: the new plant as it was last left.
  PlantPose _flightPose() {
    final state = widget.storage.load(_flightPlant).onOpen(_now());
    final shown = state.wilted ? const WaterState() : state;
    return PlantPose(
      style: PlantStyle.all[_flightPlant],
      stemLength: _stemTarget(shown),
      leafScales: _leafTargets(shown),
      droop: 0,
      colorWilt: 0,
      tilt: 0,
      flowerScale: shown.bloomed ? 1 : 0,
      flowerRotation: 0,
    );
  }

  Widget _buildFlight() {
    return AnimatedBuilder(
      animation: _flight,
      builder: (context, _) {
        final from = _flightFrom;
        final to = _flightTo;
        if (from == null || to == null) return const SizedBox.shrink();
        final t = Curves.easeInOutCubic.transform(_flight.value);
        // A gentle arc: it lifts as it crosses the screen.
        final rect = Rect.lerp(
          from,
          to,
          t,
        )!.translate(0, -60 * math.sin(t * math.pi));
        return Stack(
          children: [
            Positioned.fromRect(
              rect: rect,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: 0.18 * math.sin(t * math.pi),
                  child: CustomPaint(
                    painter: PlantPainter(pose: _flightPose, repaint: _flight),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openStats() {
    showStatsSheet(
      context,
      storage: widget.storage,
      state: _state,
      today: _now(),
    );
  }

  void _onFlowerTick() {
    // The burst waits for the last petal to open.
    if (_burstFired) return;
    if (_flower.status == AnimationStatus.forward && _flower.value >= 0.86) {
      _burstFired = true;
      _sfx.play('chime');
      if (!_reduceMotion) {
        _burst.forward(from: 0);
        _confetti.forward(from: 0);
      }
    }
  }

  // ---- Copy ----------------------------------------------------------------

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String get _dateLine =>
      '${_weekdays[_today.weekday - 1]}, '
      '${_months[_today.month - 1]} ${_today.day}';

  TextStyle get _statusStyle => TextStyle(
    fontFamily: 'Fredoka',
    fontSize: 20,
    fontWeight: FontWeight.w500,
    color: _ink,
  );

  String get _subLine {
    if (_state.wilted) return 'You skipped a day. One glass revives $_name.';
    if (_state.glasses == 0) return '$_name is thirsty.';
    if (_state.bloomed) return 'Goal reached. $_name bloomed.';
    return '$_name is growing nicely.';
  }

  String? get _badgeLabel {
    if (_state.wilted) return 'Streak lost';
    if (_state.streak == 0) return null;
    return '${_state.streak} ${_state.streak == 1 ? 'day' : 'days'}';
  }

  // ---- Layout --------------------------------------------------------------

  /// Fades and slides [child] in during its slice of the intro.
  Widget _arrive(
    Widget child, {
    required double from,
    required double to,
    Offset offset = const Offset(0, 0.35),
    Curve curve = Curves.easeOutCubic,
  }) {
    final window = _intro.drive(
      CurveTween(curve: Interval(from, to, curve: curve)),
    );
    return FadeTransition(
      opacity: _intro.drive(CurveTween(curve: Interval(from, to))),
      child: SlideTransition(
        position: Tween(begin: offset, end: Offset.zero).animate(window),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _sky = Sky.forLook(_look, _hour);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Sky, bubbles and a pool of water that rises with each glass.
          Positioned.fill(child: IgnorePointer(child: _buildBackground())),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _arrive(
                    _buildHeader(),
                    from: 0,
                    to: 0.5,
                    offset: const Offset(0, -0.4),
                  ),
                  Expanded(child: LayoutBuilder(builder: _buildCentre)),
                  _arrive(
                    _buildHint(),
                    from: 0.45,
                    to: 1,
                    offset: const Offset(0, 1.1),
                    curve: Curves.easeOutBack,
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(child: _buildFlight()),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _GooPainter(
                  _goo,
                  from: () => _gooFrom,
                  to: () => _gooTo,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: ConfettiPainter(
                    _confetti,
                    colours: [_style.petal, _style.seed, _style.leaf],
                    centre: _style.flowerCentre,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _backdrop(AppLook look) => LivingBackground(
    key: ValueKey(look),
    level: _state.wilted ? 0.03 : 0.05 + 0.17 * _state.glasses / 8,
    warm: _style.petal,
    cool: _style.leaf,
    calm: _reduceMotion,
    hour: _hour,
    look: look,
    weather: true,
  );

  /// The background; while the theme changes, the new one spreads out in a
  /// growing circle over the old.
  Widget _buildBackground() {
    return AnimatedBuilder(
      animation: _reveal,
      builder: (context, _) {
        if (!_reveal.isAnimating || _lookFrom == _look) return _backdrop(_look);
        final size = MediaQuery.sizeOf(context);
        final reach = size.height + size.width;
        return Stack(
          fit: StackFit.expand,
          children: [
            _backdrop(_lookFrom),
            ClipPath(
              clipper: _CircleClipper(
                _revealAt,
                reach * Curves.easeInOutCubic.transform(_reveal.value),
              ),
              child: _backdrop(_look),
            ),
          ],
        );
      },
    );
  }

  /// Text inside the panel: light on the dark neon glass, dark otherwise.
  Color get _ink => _look == AppLook.neon ? Colors.white : _primaryText;
  Color get _inkSoft => _look == AppLook.neon
      ? Colors.white.withValues(alpha: 0.75)
      : _secondaryText;

  /// The sky right now; text drawn straight on it turns light at night.
  Sky _sky = Sky.at(12);
  Color get _onSky => _sky.dark ? Colors.white : _primaryText;
  Color get _onSkySoft => _sky.dark
      ? Colors.white.withValues(alpha: 0.85)
      : const Color(0xFF4A4A4A);

  Widget _headerButton({
    required VoidCallback onPressed,
    required String tooltip,
    required IconData icon,
    required Object state,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) => RotationTransition(
          turns: Tween(begin: 0.75, end: 1.0).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        // A white glass chip keeps the icon readable on any sky.
        child: Container(
          key: ValueKey(state),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.88),
            border: Border.all(color: Colors.white),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F1C5BA3),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: const Color(0xFF2F6FB5), size: 19),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final badge = _badgeLabel;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _dateLine,
                style: TextStyle(fontSize: 13, color: _onSkySoft),
              ),
              const SizedBox(height: 2),
              // The name opens the plant picker.
              InkWell(
                onTap: _choosePlant,
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _swapText(
                      _name,
                      TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: _onSky,
                      ),
                    ),
                    Icon(Icons.expand_more_rounded, color: _onSkySoft),
                  ],
                ),
              ),
            ],
          ),
        ),
        _headerButton(
          onPressed: _openLook,
          tooltip: 'Look and feel',
          icon: Icons.palette_rounded,
          state: 0,
        ),
        _headerButton(
          onPressed: _openStats,
          tooltip: 'History',
          icon: Icons.bar_chart_rounded,
          state: 0,
        ),
        const SizedBox(width: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animation) => ScaleTransition(
            scale: animation,
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: badge == null
              ? const SizedBox.shrink()
              : AnimatedBuilder(
                  key: ValueKey(badge),
                  animation: _badgePulse,
                  builder: (context, child) {
                    final v = _badgePulse.value;
                    final beat = v > 0 && v < 1 ? math.sin(v * math.pi) : 0.0;
                    return Transform.scale(
                      scale: 1 + 0.16 * beat,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          shadows: [
                            BoxShadow(
                              color: const Color(0xFFEF9F27)
                                  .withValues(alpha: 0.6 * beat),
                              blurRadius: 18 * beat,
                              spreadRadius: 3 * beat,
                            ),
                          ],
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                    decoration: const ShapeDecoration(
                      color: _badgeBackground,
                      shape: StadiumBorder(),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _state.wilted
                              ? Icons.heart_broken_rounded
                              : Icons.local_fire_department_rounded,
                          size: 16,
                          color: _state.wilted
                              ? _badgeText
                              : const Color(0xFFE8731A),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          badge,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _badgeText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildCentre(BuildContext context, BoxConstraints constraints) {
    // About 60% of the screen width, shrinking only if the screen is short.
    final screenWidth = MediaQuery.sizeOf(context).width;
    final roomForPlant = math.max(0.0, constraints.maxHeight - 228);
    final plantWidth = math.min(screenWidth * 0.6, roomForPlant * 200 / 190);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Semantics(
          label: '$_name the plant',
          image: true,
          child: GestureDetector(
            onTapDown: (_) => _press.forward(),
            onTapUp: _onPlantTapUp,
            onTapCancel: _press.reverse,
            onHorizontalDragUpdate: _onBendUpdate,
            onHorizontalDragEnd: _onBendEnd,
            child: AnimatedBuilder(
              animation: _press,
              builder: (context, child) {
                final p = Curves.easeOut.transform(_press.value);
                return Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(
                    1 + 0.025 * p,
                    1 - 0.035 * p,
                    1,
                  ),
                  child: child,
                );
              },
              // The real plant steps aside while its replacement flies in.
              child: Opacity(
                opacity: _flightFrom == null ? 1 : 0,
                child: RepaintBoundary(
                  child: CustomPaint(
                    key: _plantKey,
                    size: Size(plantWidth, plantWidth * 190 / 200),
                    painter: PlantPainter(pose: _pose, repaint: _plantRepaint),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _arrive(
          from: 0.15,
          to: 0.7,
          GlassPanel(
            look: _look,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Only the number rolls over, like an odometer.
                _arrive(
                  from: 0.2,
                  to: 0.65,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRect(
                        child: _swapText('${_state.glasses}', _statusStyle),
                      ),
                      Text(
                        ' of ${WaterState.goal} glasses',
                        style: _statusStyle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                _arrive(
                  from: 0.3,
                  to: 0.75,
                  _swapText(_subLine, TextStyle(fontSize: 14, color: _inkSoft)),
                ),
                const SizedBox(height: 18),
                _buildDroplets(),
                // Undo stays for the whole day while there is a glass to take back.
                SizedBox(
                  height: 48,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.8, end: 1.0).animate(animation),
                        child: child,
                      ),
                    ),
                    child: !_canUndo
                        ? const SizedBox.shrink()
                        : Row(
                            key: ValueKey('actions${_state.bloomed}'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _pill(Icons.undo_rounded, 'Undo', _undo),
                              if (_state.bloomed) ...[
                                const SizedBox(width: 10),
                                _pill(Icons.replay_rounded, 'Replay', _replay),
                              ],
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// A small white pill button, used under the droplets.
  Widget _pill(IconData icon, String label, VoidCallback onPressed) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: _primaryText,
        backgroundColor: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x55378ADD),
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const StadiumBorder(side: BorderSide(color: Color(0xFFD6E8FA))),
        textStyle: const TextStyle(
          fontFamily: 'Fredoka',
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      icon: Icon(icon, size: 17, color: _blue),
      label: Text(label),
    );
  }

  /// Text that slides up and cross-fades when it changes.
  Widget _swapText(String text, TextStyle style) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(text);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: Offset(0, incoming ? 0.6 : -0.6),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }

  Widget _buildDroplets() {
    final newest = _state.glasses - 1;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: Listenable.merge([_pop, _intro, _confetti]),
        builder: (context, _) {
          return Row(
            key: _dropsKey,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < WaterState.goal; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Transform.scale(
                    scale: _dropletScale(i, i == newest),
                    // The newest droplet stays empty until its water arrives.
                    child: GlassDroplet(
                      filled: i < _state.glasses && i != _gooIndex,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  double _dropletScale(int i, bool newest) {
    // Intro: droplets pop in one after another.
    final arrive = Curves.easeOutBack.transform(
      seg(_intro.value, 0.3 + i * 0.05, 0.6 + i * 0.05),
    );
    // Bloom: a wave runs along the row.
    final c = _confetti.value;
    final wave = c > 0 && c < 1
        ? math.sin(seg(c, i * 0.035, i * 0.035 + 0.16) * math.pi)
        : 0.0;
    final pop = newest ? _popScale.evaluate(_pop) : 1.0;
    return arrive * pop * (1 + 0.3 * wave);
  }

  /// There is no button: you water the plant by tapping the can.
  Widget _buildHint() {
    final text = _state.bloomed
        ? '$_name has had all eight glasses today'
        : 'Tap the watering can to give $_name a glass';
    return SizedBox(
      height: 48,
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Container(
            key: ValueKey(text),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: ShapeDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              shape: const StadiumBorder(),
              shadows: const [
                BoxShadow(
                  color: Color(0x22378ADD),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _state.bloomed
                      ? Icons.check_circle_rounded
                      : Icons.touch_app_rounded,
                  size: 18,
                  color: _blue,
                ),
                const SizedBox(width: 8),
                Text(
                  text,
                  style: const TextStyle(fontSize: 13, color: _primaryText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clips to a circle of [radius] around [centre]: the theme reveal.
class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper(this.centre, this.radius);

  final Offset centre;
  final double radius;

  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: centre, radius: radius));

  @override
  bool shouldReclip(_CircleClipper old) =>
      old.radius != radius || old.centre != centre;
}

/// A gooey blob of water that stretches out of the soil, arcs across to a
/// droplet and sinks into it, trailing smaller beads behind.
class _GooPainter extends CustomPainter {
  _GooPainter(this.progress, {required this.from, required this.to})
    : super(repaint: progress);

  final Animation<double> progress;
  final Offset Function() from;
  final Offset Function() to;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final a = from();
    final b = to();
    final control = Offset((a.dx + b.dx) / 2 + 70, math.min(a.dy, b.dy) - 30);
    Offset along(double u) {
      final v = Curves.easeInOut.transform(u.clamp(0.0, 1.0));
      final w = 1 - v;
      return a * (w * w) + control * (2 * w * v) + b * (v * v);
    }

    final head = along(t);
    final sink = seg(t, 0.82, 1);
    final radius = 9.0 * (1 - 0.55 * sink) * seg(t, 0, 0.12);
    final body = Paint()..color = const Color(0xFF378ADD);

    // The neck: a taper from where it started to the head, thinning out
    // and snapping as the blob gets away.
    final neck = 1 - seg(t, 0.1, 0.42);
    if (neck > 0.01) {
      final back = along(t * 0.35);
      final dir = head - back;
      final len = math.max(dir.distance, 0.001);
      final n = Offset(-dir.dy, dir.dx) / len;
      canvas.drawPath(
        Path()
          ..moveTo(back.dx + n.dx * 5 * neck, back.dy + n.dy * 5 * neck)
          ..quadraticBezierTo(
            (back.dx + head.dx) / 2,
            (back.dy + head.dy) / 2,
            head.dx + n.dx * radius * 0.8,
            head.dy + n.dy * radius * 0.8,
          )
          ..lineTo(head.dx - n.dx * radius * 0.8, head.dy - n.dy * radius * 0.8)
          ..quadraticBezierTo(
            (back.dx + head.dx) / 2,
            (back.dy + head.dy) / 2,
            back.dx - n.dx * 5 * neck,
            back.dy - n.dy * 5 * neck,
          )
          ..close(),
        body,
      );
      canvas.drawCircle(back, 5 * neck, body);
    }

    // Beads that trail behind and catch up.
    for (var k = 1; k <= 4; k++) {
      final lag = t - k * 0.055 * (1 - sink);
      if (lag <= 0.02) continue;
      canvas.drawCircle(along(lag), radius * (0.62 - k * 0.1), body);
    }

    canvas.drawCircle(
      head,
      radius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.5),
          colors: [Color(0xFF9AD2FC), Color(0xFF378ADD), Color(0xFF1F63B0)],
          stops: [0, 0.6, 1],
        ).createShader(Rect.fromCircle(center: head, radius: radius)),
    );
    canvas.drawCircle(
      head.translate(-radius * 0.35, -radius * 0.38),
      radius * 0.22,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_GooPainter old) => false;
}
