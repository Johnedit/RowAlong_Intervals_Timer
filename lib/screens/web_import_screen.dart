import 'package:flutter/material.dart';
import '../services/csv_import.dart';
import '../services/web_workout_api.dart';

/// Lists workouts saved via the RowAlong Timer Workouts web app and lets
/// the user pick one. On selection, pops back to the settings screen
/// with the parsed intervals (or null if the user backs out).
class WebImportScreen extends StatefulWidget {
  const WebImportScreen({super.key});

  @override
  State<WebImportScreen> createState() => _WebImportScreenState();
}

class _WebImportScreenState extends State<WebImportScreen> {
  List<WebWorkoutSummary>? _workouts;
  String? _error;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _workouts = null;
    });
    try {
      final workouts = await WebWorkoutApi.list();
      if (mounted) setState(() => _workouts = workouts);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _select(WebWorkoutSummary summary) async {
    setState(() => _importing = true);
    try {
      final csv = await WebWorkoutApi.fetchCsv(summary.id);
      final intervals = CsvImporter.parse(csv);
      if (mounted) Navigator.of(context).pop(intervals);
    } catch (e) {
      if (mounted) {
        setState(() => _importing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import from Web'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _load,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_importing) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    if (_workouts == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_workouts!.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No workouts saved yet.\nAdd one at rowalong.com/timerworkouts.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: _workouts!.length,
      itemBuilder: (context, index) {
        final w = _workouts![index];
        return ListTile(
          title: Text(w.name),
          subtitle: Text(_formatDate(w.updatedAt)),
          trailing: const Icon(Icons.download),
          onTap: () => _select(w),
        );
      },
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
          '${dt.day.toString().padLeft(2, '0')} $h:$min';
    } catch (_) {
      return iso;
    }
  }
}
