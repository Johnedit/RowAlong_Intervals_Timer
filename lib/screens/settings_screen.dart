import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/workout_interval.dart';
import '../../services/csv_import.dart';
import '../../services/workout_store.dart';
import 'web_import_screen.dart';

/// Settings screen where the workout is built: an ordered, editable list
/// of intervals. Returns `true` via Navigator.pop when saved, so the
/// home screen knows to reload.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// Holds the editing controllers for one interval row.
class _IntervalForm {
  final key = UniqueKey();
  final TextEditingController hh;
  final TextEditingController mm;
  final TextEditingController ss;
  final TextEditingController spm;
  final TextEditingController intensity;
  bool selected = false;

  _IntervalForm({
    String hh = '',
    String mm = '',
    String ss = '',
    String spm = '',
    String intensity = '',
  })  : hh = TextEditingController(text: hh),
        mm = TextEditingController(text: mm),
        ss = TextEditingController(text: ss),
        spm = TextEditingController(text: spm),
        intensity = TextEditingController(text: intensity);

  factory _IntervalForm.fromInterval(WorkoutInterval i) {
    final total = i.durationSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    return _IntervalForm(
      hh: h.toString(),
      mm: m.toString(),
      ss: s.toString(),
      spm: i.spm,
      intensity: i.intensity,
    );
  }

  WorkoutInterval toInterval() {
    final h = int.tryParse(hh.text) ?? 0;
    final m = int.tryParse(mm.text) ?? 0;
    final s = int.tryParse(ss.text) ?? 0;
    return WorkoutInterval(
      durationSeconds: h * 3600 + m * 60 + s,
      spm: spm.text,
      intensity: intensity.text,
    );
  }

  /// Creates a new, unselected form with the same values as this one.
  _IntervalForm duplicate() {
    return _IntervalForm(
      hh: hh.text,
      mm: mm.text,
      ss: ss.text,
      spm: spm.text,
      intensity: intensity.text,
    );
  }

  void dispose() {
    hh.dispose();
    mm.dispose();
    ss.dispose();
    spm.dispose();
    intensity.dispose();
  }
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<_IntervalForm> _forms = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final intervals = await WorkoutStore.load();
    setState(() {
      _forms = intervals.isEmpty
          ? [_IntervalForm()]
          : intervals.map((i) => _IntervalForm.fromInterval(i)).toList();
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final f in _forms) {
      f.dispose();
    }
    super.dispose();
  }

  void _addInterval() {
    setState(() => _forms.add(_IntervalForm()));
  }

  void _removeInterval(int index) {
    setState(() {
      _forms[index].dispose();
      _forms.removeAt(index);
    });
  }

  bool get _hasSelection => _forms.any((f) => f.selected);

  void _duplicateSelected() {
    final duplicates =
        _forms.where((f) => f.selected).map((f) => f.duplicate()).toList();
    setState(() {
      _forms.addAll(duplicates);
      for (final f in _forms) {
        f.selected = false;
      }
    });
  }

  Future<void> _importCsv() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.isEmpty) return;

      final path = result.files.single.path;
      if (path == null) {
        throw CsvImportException('Could not read the selected file.');
      }

      final content = await File(path).readAsString();
      final intervals = CsvImporter.parse(content);

      setState(() {
        for (final f in _forms) {
          f.dispose();
        }
        _forms = intervals.map((i) => _IntervalForm.fromInterval(i)).toList();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported ${intervals.length} intervals. Tap Save to keep them.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  Future<void> _importFromWeb() async {
    final intervals = await Navigator.of(context).push<List<WorkoutInterval>>(
      MaterialPageRoute(builder: (_) => const WebImportScreen()),
    );
    if (intervals == null) return;

    setState(() {
      for (final f in _forms) {
        f.dispose();
      }
      _forms = intervals.map((i) => _IntervalForm.fromInterval(i)).toList();
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${intervals.length} intervals. Tap Save to keep them.',
          ),
        ),
      );
    }
  }

  Future<void> _save() async {
    final intervals = _forms.map((f) => f.toInterval()).toList();
    await WorkoutStore.save(intervals);
    if (mounted) Navigator.of(context).pop(true);
  }

  /// A single scale factor derived from the screen's shortest side, used
  /// throughout this screen so text and spacing grow consistently on a
  /// tablet and shrink consistently on a small phone, rather than every
  /// widget using its own fixed pixel values.
  double _scale(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return (shortestSide / 400).clamp(0.85, 1.6);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final scale = _scale(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_download),
            iconSize: 24 * scale,
            tooltip: 'Import from Web',
            onPressed: _importFromWeb,
          ),
          IconButton(
            icon: const Icon(Icons.upload_file),
            iconSize: 24 * scale,
            tooltip: 'Import CSV',
            onPressed: _importCsv,
          ),
          IconButton(
            icon: const Icon(Icons.copy_all),
            iconSize: 24 * scale,
            tooltip: 'Duplicate selected',
            onPressed: _hasSelection ? _duplicateSelected : null,
          ),
          IconButton(
            icon: const Icon(Icons.check),
            iconSize: 24 * scale,
            tooltip: 'Save',
            onPressed: _save,
          ),
        ],
      ),
      body: ReorderableListView.builder(
        padding: EdgeInsets.fromLTRB(12, 12, 12, 80 * scale),
        itemCount: _forms.length,
        onReorder: (oldIndex, newIndex) {
          setState(() {
            if (newIndex > oldIndex) newIndex -= 1;
            final item = _forms.removeAt(oldIndex);
            _forms.insert(newIndex, item);
          });
        },
        itemBuilder: (context, index) {
          final form = _forms[index];
          return Card(
            key: form.key,
            margin: EdgeInsets.symmetric(vertical: 6 * scale),
            child: Padding(
              padding: EdgeInsets.all(10 * scale),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 28 * scale,
                    child: Text(
                      '${index + 1}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16 * scale,
                      ),
                    ),
                  ),
                  Checkbox(
                    value: form.selected,
                    onChanged: (value) {
                      setState(() => form.selected = value ?? false);
                    },
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4 * scale),
                      child: Icon(Icons.drag_handle, size: 22 * scale),
                    ),
                  ),
                  SizedBox(width: 8 * scale),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _fieldColumn(
                            scale: scale,
                            header: 'DURATION',
                            child: Row(
                              children: [
                                _timeField(form.hh, 'HH', scale),
                                _colon(scale),
                                _timeField(form.mm, 'MM', scale),
                                _colon(scale),
                                _timeField(form.ss, 'SS', scale),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          flex: 2,
                          child: _fieldColumn(
                            scale: scale,
                            header: 'SPM',
                            child: TextField(
                              controller: form.spm,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: TextStyle(fontSize: 16 * scale),
                              decoration: const InputDecoration(
                                isDense: true,
                                hintText: 'e.g. 22',
                              ),
                              onTap: () => SystemChannels.textInput
                                  .invokeMethod('TextInput.show'),
                            ),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          flex: 4,
                          child: _fieldColumn(
                            scale: scale,
                            header: 'INTENSITY',
                            child: TextField(
                              controller: form.intensity,
                              style: TextStyle(fontSize: 16 * scale),
                              decoration: const InputDecoration(
                                isDense: true,
                                hintText: 'e.g. Easy Spin',
                              ),
                              onTap: () => SystemChannels.textInput
                                  .invokeMethod('TextInput.show'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, size: 22 * scale),
                    onPressed:
                        _forms.length > 1 ? () => _removeInterval(index) : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addInterval,
        tooltip: 'Add interval',
        child: Icon(Icons.add, size: 24 * scale),
      ),
    );
  }

  /// A small grey header label above a field, used to give Duration / SPM
  /// / Intensity a shared column-header look instead of each field having
  /// its own floating label (which takes more vertical space).
  Widget _fieldColumn({
    required double scale,
    required String header,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          header,
          style: TextStyle(
            fontSize: 11 * scale,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: Colors.grey,
          ),
        ),
        SizedBox(height: 4 * scale),
        child,
      ],
    );
  }

  Widget _colon(double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 2 * scale),
      child: Text(':', style: TextStyle(fontSize: 16 * scale)),
    );
  }

  Widget _timeField(
    TextEditingController controller,
    String hint,
    double scale,
  ) {
    return SizedBox(
      width: 40 * scale,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 2,
        style: TextStyle(fontSize: 16 * scale),
        decoration: InputDecoration(
          counterText: '',
          isDense: true,
          hintText: hint,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onTap: () => SystemChannels.textInput.invokeMethod('TextInput.show'),
      ),
    );
  }
}
