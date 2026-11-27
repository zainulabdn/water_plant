import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'congrats_dialog.dart';
import 'plant_painter.dart';
import 'plant_picker.dart';
import 'stats_sheet.dart';
import 'storage.dart';
import 'water_state.dart';

const _blue = Color(0xFF378ADD);
const _emptyDroplet = Color(0xFFB4B2A9);
const _primaryText = Color(0xFF1F1F1F);
const _secondaryText = Color(0xFF6B6B6B);
const _badgeBackground = Color(0xFFFAEEDA);
const _badgeText = Color(0xFF633806);

const _dropMs = 400;
const _rippleAtMs = 350;
const _commitAtMs = 380;

const _degrees = math.pi / 180;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.storage, this.clock});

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
  late final AnimationController _flower = _controller(700);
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

  late final Listenable _plantRepaint = Listenable.merge([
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

    _today = _now();
    _loadPlant();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reduceMotion ? _intro.value = 1 : _intro.forward();
      _presentPlant();
    });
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
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _updateSway();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncDay();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in [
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
    final flower = Curves.easeOutBack.transform(_flower.value);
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
      tilt: (sway + 16 * wilt) * _degrees,
      flowerScale: flower,
      flowerRotation: -120 * (1 - flower) * _degrees,
      drop: _progress(_drop),
      ripple: _progress(_ripple),
      burst: _progress(_burst),
      sway: swing,
      grow: _progress(_grow),
      ambient: _reduceMotion ? null : _ambient.value,
      canScale: Curves.easeOutBack.transform(_canShow.value),
      canPour: _can.value,
      canHint: _state.glasses == 0 && !_busy,
    );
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
    _pop.forward(from: 0);
    if (!_reduceMotion) _grow.forward(from: 0);
    HapticFeedback.lightImpact();
    if (next.bloomed && !previous.bloomed) {
      _burstFired = false;
      _flower.forward(from: 0);
      HapticFeedback.mediumImpact();
      _celebrate();
    }
    _busy = false;
    _updateSway();
  }

  // ---- Undo, plant tap, stats ----------------------------------------------

  /// Once the bloom and burst have played, the congratulations card pops up.
  Future<void> _celebrate() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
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
    HapticFeedback.selectionClick();
  }

  Future<void> _choosePlant() async {
    final picked = await showPlantPicker(context, selected: _plant);
    if (picked == null || picked == _plant || !mounted || _busy) return;
    widget.storage.setPlantIndex(picked);
    HapticFeedback.selectionClick();
    // Each plant has its own drops: load this one's and grow it in.
    setState(() {
      _plant = picked;
      _loadPlant();
    });
    _presentPlant();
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
    // Burst starts 350 ms into the 700 ms bloom.
    if (_burstFired) return;
    if (_flower.status == AnimationStatus.forward && _flower.value >= 0.5) {
      _burstFired = true;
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

  static const _statusStyle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    color: _primaryText,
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
    return '${_state.streak} day streak';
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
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
                style: const TextStyle(fontSize: 13, color: _secondaryText),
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
                      const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: _primaryText,
                      ),
                    ),
                    const Icon(
                      Icons.expand_more_rounded,
                      color: _secondaryText,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _openStats,
          tooltip: 'History',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.bar_chart_rounded, color: _secondaryText),
        ),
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
              : Container(
                  key: ValueKey(badge),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: const ShapeDecoration(
                    color: _badgeBackground,
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _badgeText,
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
    final roomForPlant = math.max(0.0, constraints.maxHeight - 170);
    final plantWidth = math.min(screenWidth * 0.6, roomForPlant * 200 / 190);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Semantics(
          label: '$_name the plant',
          image: true,
          child: GestureDetector(
            onTap: _onTap,
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(plantWidth, plantWidth * 190 / 200),
                painter: PlantPainter(pose: _pose, repaint: _plantRepaint),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        // Only the number rolls over, like an odometer.
        _arrive(
          from: 0.2,
          to: 0.65,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRect(child: _swapText('${_state.glasses}', _statusStyle)),
              const Text(' of ${WaterState.goal} glasses', style: _statusStyle),
            ],
          ),
        ),
        const SizedBox(height: 4),
        _arrive(
          from: 0.3,
          to: 0.75,
          _swapText(
            _subLine,
            const TextStyle(fontSize: 14, color: _secondaryText),
          ),
        ),
        const SizedBox(height: 18),
        _buildDroplets(),
        // Undo stays for the whole day while there is a glass to take back.
        SizedBox(
          height: 40,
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
                : TextButton.icon(
                    key: const ValueKey('undo'),
                    onPressed: _undo,
                    style: TextButton.styleFrom(
                      foregroundColor: _secondaryText,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Undo'),
                  ),
          ),
        ),
      ],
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
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < WaterState.goal; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Transform.scale(
                    scale: _dropletScale(i, i == newest),
                    child: Icon(
                      Icons.water_drop,
                      size: 24,
                      color: i < _state.glasses ? _blue : _emptyDroplet,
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
          child: Row(
            key: ValueKey(text),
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
                style: const TextStyle(fontSize: 14, color: _secondaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
