import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/workout_interval.dart';
import '../services/workout_store.dart';
import 'settings_screen.dart';

/// The main display used while filming. Black background, big green text.
///
/// Layout:
///  - Left half (full height): countdown stopwatch + current interval info
///  - Top right (half height): next interval
///  - Bottom right (half height): the interval after that
///
/// The dividing lines are drawn once, in a single Stack anchored to the
/// exact same LayoutBuilder constraints used to size the panels, so they
/// always land precisely on the panel boundaries regardless of screen
/// size or density.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const green = Color(0xFF00FF66);
  static const orange = Color(0xFFFF9100);
  static const brightBlue = Color(0xFF00BFFF);

  List<WorkoutInterval> _intervals = [];
  int _currentIndex = 0;
  int _remaining = 0;
  Timer? _timer;
  // Epoch: the real-world timestamp and timer state when play was last pressed.
  // Every tick computes position from elapsed wall-clock time rather than
  // counting ticks, so drift can never accumulate over a long workout.
  DateTime? _epochTime;
  int _epochIndex = 0;
  int _epochRemaining = 0;
  bool _isRunning = false;
  bool _isComplete = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _load();
  }

  Future<void> _load() async {
    final intervals = await WorkoutStore.load();
    setState(() {
      _intervals = intervals;
      _currentIndex = 0;
      _remaining = intervals.isNotEmpty ? intervals[0].durationSeconds : 0;
      _isComplete = false;
      _isRunning = false;
      _loading = false;
    });
  }

  void _setEpoch() {
    _epochTime = DateTime.now();
    _epochIndex = _currentIndex;
    _epochRemaining = _remaining;
  }

  void _tick(Timer t) {
    if (!_isRunning || _epochTime == null) return;
    final elapsedSec =
        DateTime.now().difference(_epochTime!).inMilliseconds / 1000.0;
    double rem = _epochRemaining - elapsedSec;
    int idx = _epochIndex;
    // Walk forward through intervals to find where we actually are.
    while (rem <= 0) {
      idx++;
      if (idx >= _intervals.length) {
        t.cancel();
        _timer = null;
        setState(() {
          _isComplete = true;
          _isRunning = false;
        });
        return;
      }
      rem += _intervals[idx].durationSeconds;
    }
    final newRemaining = rem.ceil();
    if (idx != _currentIndex || newRemaining != _remaining) {
      setState(() {
        _currentIndex = idx;
        _remaining = newRemaining;
      });
    }
  }

  void _togglePlayPause() {
    if (_intervals.isEmpty || _isComplete) return;
    if (_isRunning) {
      _timer?.cancel();
      _timer = null;
      setState(() => _isRunning = false);
    } else {
      _setEpoch();
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(milliseconds: 100), _tick);
    }
  }

  void _reset() {
    _timer?.cancel();
    _timer = null;
    _epochTime = null;
    setState(() {
      _currentIndex = 0;
      _remaining = _intervals.isNotEmpty ? _intervals[0].durationSeconds : 0;
      _isRunning = false;
      _isComplete = false;
    });
  }

  void _skip() {
    if (_intervals.isEmpty || _isComplete) return;
    final next = _currentIndex + 1;
    if (next >= _intervals.length) {
      _timer?.cancel();
      _timer = null;
      setState(() {
        _isComplete = true;
        _isRunning = false;
      });
      return;
    }
    setState(() {
      _currentIndex = next;
      _remaining = _intervals[next].durationSeconds;
    });
    if (_isRunning) _setEpoch();
  }

  Future<void> _openSettings() async {
    final wasRunning = _isRunning;
    _timer?.cancel();
    _timer = null;
    setState(() => _isRunning = false);
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    if (result == true) {
      await _load();
    } else if (wasRunning) {
      _setEpoch();
      setState(() => _isRunning = true);
      _timer = Timer.periodic(const Duration(milliseconds: 100), _tick);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  WorkoutInterval? get _current =>
      _intervals.isNotEmpty && _currentIndex < _intervals.length
          ? _intervals[_currentIndex]
          : null;

  WorkoutInterval? get _next => _currentIndex + 1 < _intervals.length
      ? _intervals[_currentIndex + 1]
      : null;

  WorkoutInterval? get _afterNext => _currentIndex + 2 < _intervals.length
      ? _intervals[_currentIndex + 2]
      : null;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: green)),
      );
    }

    if (_intervals.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'No workout set up',
                style: TextStyle(color: green, fontSize: 28),
              ),
              const SizedBox(height: 24),
              IconButton(
                icon: const Icon(Icons.settings, color: green, size: 48),
                onPressed: _openSettings,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildControlBar(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final halfWidth = constraints.maxWidth / 2;
                  final halfHeight = constraints.maxHeight / 2;
                  return Stack(
                    children: [
                      Row(
                        children: [
                          Expanded(child: _buildCurrentColumn()),
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  child: _buildIntervalPanel(
                                    label: 'NEXT',
                                    interval: _next,
                                    color: orange,
                                  ),
                                ),
                                Expanded(
                                  child: _buildIntervalPanel(
                                    label: 'AFTER NEXT',
                                    interval: _afterNext,
                                    color: brightBlue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      // Vertical divider, full height, exactly at the
                      // midpoint of the same constraints the Row uses.
                      Positioned(
                        left: halfWidth,
                        top: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Container(width: 1, color: green),
                        ),
                      ),
                      // Horizontal divider, right half only, exactly at
                      // the midpoint of the same constraints the right
                      // Column uses.
                      Positioned(
                        left: halfWidth,
                        right: 0,
                        top: halfHeight,
                        child: IgnorePointer(
                          child: Container(height: 1, color: green),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Text(
            'Interval ${_currentIndex + 1} / ${_intervals.length}',
            style: const TextStyle(color: green, fontSize: 20),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.refresh, color: green),
            iconSize: 32,
            onPressed: _reset,
            tooltip: 'Reset',
          ),
          IconButton(
            icon: Icon(
              _isRunning ? Icons.pause : Icons.play_arrow,
              color: green,
            ),
            iconSize: 32,
            onPressed: _togglePlayPause,
            tooltip: _isRunning ? 'Pause' : 'Start',
          ),
          IconButton(
            icon: const Icon(Icons.skip_next, color: green),
            iconSize: 32,
            onPressed: _skip,
            tooltip: 'Skip to next interval',
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: green),
            iconSize: 32,
            onPressed: _openSettings,
            tooltip: 'Settings',
          ),
        ],
      ),
    );
  }

  /// The clock gets the lion's share of the vertical space (flex 5 of 7)
  /// so that, after it scales to fill that box, width is almost always
  /// the binding constraint — meaning the digits stretch edge-to-edge
  /// across the left half rather than being squeezed by height.
  Widget _buildCurrentColumn() {
    if (_isComplete) {
      return const Center(
        child: Text(
          'WORKOUT\nCOMPLETE',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
            fontSize: 56,
          ),
        ),
      );
    }
    final current = _current;
    return Column(
      children: [
        Expanded(
          flex: 5,
          child: Center(
            child: FittedBox(
              fit: BoxFit.contain,
              child: Text(
                formatSeconds(_remaining),
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                  fontSize: 260,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        ),
        if (current != null)
          Expanded(
            flex: 2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Text(
                        current.spm,
                        style: const TextStyle(
                          color: green,
                          fontWeight: FontWeight.bold,
                          fontSize: 80,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Text(
                        current.intensity,
                        style: const TextStyle(color: green, fontSize: 80),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildIntervalPanel({
    required String label,
    required WorkoutInterval? interval,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 18,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: interval == null
                ? Center(
              child: Text('—', style: TextStyle(color: color, fontSize: 60)),
            )
                : Column(
              children: [
                Expanded(
                  flex: 3,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Text(
                        interval.formattedDuration,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 160,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: Text(
                            interval.spm,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 60,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: Text(
                            interval.intensity,
                            style: TextStyle(
                              color: color,
                              fontSize: 50,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}