import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/quran_utils.dart';
import '../../../../domain/entities/online/quran_portion.dart';
import '../../../../domain/services/online/quran_portion_resolver.dart';

class QuranPortionPicker extends StatefulWidget {
  const QuranPortionPicker({
    super.key,
    this.initialPortion,
    this.surahNames = const {},
    required this.onChanged,
  });

  final QuranPortion? initialPortion;
  final Map<int, String> surahNames;
  final ValueChanged<QuranPortion?> onChanged;

  @override
  State<QuranPortionPicker> createState() => _QuranPortionPickerState();
}

class _QuranPortionPickerState extends State<QuranPortionPicker> {
  static const _resolver = QuranPortionResolver();

  late RecitationType _recitationType;
  late SelectionMode _mode;

  int _surahId = 1;
  int _fromAyah = 1;
  int _toAyah = 7;

  int _fromPage = 0;
  int _toPage = 0;
  late final TextEditingController _fromPageCtrl;
  late final TextEditingController _toPageCtrl;
  bool _toPageManuallyEdited = false;

  int _juzNumber = 1;
  int _fromQuarter = 1;
  int _toQuarter = 1;

  QuranPortion? _resolved;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final init = widget.initialPortion;
    _recitationType = init?.recitationType ?? RecitationType.newMemorization;
    _mode = init?.selectionMode ?? SelectionMode.surahAyah;
    if (init != null && init.segments.isNotEmpty) {
      _surahId = init.segments.first.surahId;
      _fromAyah = init.segments.first.fromAyah;
      _toAyah = init.segments.first.toAyah;
    }
    _fromPage = init?.fromPage ?? 0;
    _toPage = init?.toPage ?? 0;
    _fromPageCtrl = TextEditingController(
      text: _fromPage > 0 ? '$_fromPage' : '',
    );
    _toPageCtrl = TextEditingController(
      text: _toPage > 0 ? '$_toPage' : '',
    );
    _toPageManuallyEdited =
        init?.fromPage != null && init?.toPage != null && init!.toPage != init.fromPage;
    _juzNumber = init?.juzNumber ?? 1;
    _fromQuarter = init?.fromQuarter ?? 1;
    _toQuarter = init?.toQuarter ?? 1;
    _recompute(notify: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onChanged(_resolved);
    });
  }

  @override
  void dispose() {
    _fromPageCtrl.dispose();
    _toPageCtrl.dispose();
    super.dispose();
  }

  String _surahLabel(int id) {
    final override = widget.surahNames[id]?.trim();
    if (override != null && override.isNotEmpty) {
      return override.startsWith('سورة ') ? override : 'سورة $override';
    }
    return QuranUtils.getSurahLabel(id);
  }

  void _recompute({bool notify = true}) {
    if (_mode == SelectionMode.pageRange &&
        _fromPageCtrl.text.trim().isEmpty &&
        _toPageCtrl.text.trim().isEmpty) {
      _resolved = null;
      _validationError = null;
      if (notify) widget.onChanged(null);
      return;
    }
    try {
      final portion = switch (_mode) {
        SelectionMode.surahAyah => _resolver.resolveSurahAyah(
            recitationType: _recitationType,
            surahId: _surahId,
            fromAyah: _fromAyah,
            toAyah: _toAyah,
            surahName: _surahLabel(_surahId),
          ),
        SelectionMode.fullSurah => _resolver.resolveFullSurah(
            recitationType: _recitationType,
            surahId: _surahId,
            surahName: _surahLabel(_surahId),
          ),
        SelectionMode.pageRange => _resolver.resolvePageRange(
            recitationType: _recitationType,
            fromPage: _fromPage,
            toPage: _toPage,
          ),
        SelectionMode.juzQuarter => _resolver.resolveJuzQuarterRange(
            recitationType: _recitationType,
            juzNumber: _juzNumber,
            fromQuarter: _fromQuarter,
            toQuarter: _toQuarter,
          ),
      };
      _resolved = portion;
      _validationError = null;
    } on ValidationError catch (e) {
      _resolved = null;
      _validationError = e.message;
    }
    if (notify) widget.onChanged(_resolved);
  }

  @override
  Widget build(BuildContext context) {
    final maxAyah = QuranUtils.getAyahCount(_surahId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Recitation Type Toggle
        SegmentedButton<RecitationType>(
          segments: const [
            ButtonSegment(
              value: RecitationType.newMemorization,
              label: Text('حفظ جديد'),
            ),
            ButtonSegment(
              value: RecitationType.revision,
              label: Text('مراجعة'),
            ),
          ],
          selected: {_recitationType},
          onSelectionChanged: (s) => setState(() {
            _recitationType = s.first;
            _recompute();
          }),
        ),
        const SizedBox(height: 12),
        // 4 Selection Modes
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final mode in SelectionMode.values)
              ChoiceChip(
                label: Text(mode.arabicLabel),
                selected: _mode == mode,
                onSelected: (_) => setState(() {
                  _mode = mode;
                  _recompute();
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_mode == SelectionMode.surahAyah || _mode == SelectionMode.fullSurah)
          DropdownButtonFormField<int>(
            initialValue: _surahId,
            decoration: const InputDecoration(labelText: 'السورة'),
            items: [
              for (var i = 1; i <= 114; i++)
                DropdownMenuItem(value: i, child: Text('$i. ${_surahLabel(i)}')),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _surahId = v;
                _fromAyah = 1;
                _toAyah = QuranUtils.getAyahCount(v);
                _recompute();
              });
            },
          ),
        if (_mode == SelectionMode.surahAyah) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _fromAyah.clamp(1, maxAyah),
                  decoration: const InputDecoration(labelText: 'من آية'),
                  items: [
                    for (var i = 1; i <= maxAyah; i++)
                      DropdownMenuItem(value: i, child: Text('$i')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _fromAyah = v;
                      _recompute();
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _toAyah.clamp(1, maxAyah),
                  decoration: const InputDecoration(labelText: 'إلى آية'),
                  items: [
                    for (var i = 1; i <= maxAyah; i++)
                      DropdownMenuItem(value: i, child: Text('$i')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _toAyah = v;
                      _recompute();
                    });
                  },
                ),
              ),
            ],
          ),
        ],
        if (_mode == SelectionMode.pageRange) ...[
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _fromPageCtrl,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'من صفحة',
                    hintText: '1–604',
                  ),
                  onTap: () {
                    if (_fromPageCtrl.text.isNotEmpty) {
                      _fromPageCtrl.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _fromPageCtrl.text.length,
                      );
                    }
                  },
                  onChanged: (v) => setState(() {
                    final parsed = int.tryParse(v) ?? 0;
                    _fromPage = parsed;
                    if (!_toPageManuallyEdited) {
                      _toPage = parsed;
                      _toPageCtrl.text = v;
                    }
                    _recompute();
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _toPageCtrl,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'إلى صفحة',
                    hintText: '1–604',
                  ),
                  onTap: () {
                    if (_toPageCtrl.text.isNotEmpty) {
                      _toPageCtrl.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _toPageCtrl.text.length,
                      );
                    }
                  },
                  onChanged: (v) => setState(() {
                    final parsed = int.tryParse(v) ?? 0;
                    _toPage = parsed;
                    _toPageManuallyEdited = v.isNotEmpty && parsed != _fromPage;
                    _recompute();
                  }),
                ),
              ),
            ],
          ),
        ],
        if (_mode == SelectionMode.juzQuarter) ...[
          DropdownButtonFormField<int>(
            initialValue: _juzNumber,
            decoration: const InputDecoration(labelText: 'الجزء (1–30)'),
            items: [
              for (var i = 1; i <= 30; i++)
                DropdownMenuItem(value: i, child: Text('الجزء $i')),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _juzNumber = v;
                _recompute();
              });
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _fromQuarter,
                  decoration: const InputDecoration(labelText: 'من ربع'),
                  items: [
                    for (var i = 1; i <= 8; i++)
                      DropdownMenuItem(value: i, child: Text('الربع $i')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _fromQuarter = v;
                      _recompute();
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _toQuarter,
                  decoration: const InputDecoration(labelText: 'إلى ربع'),
                  items: [
                    for (var i = 1; i <= 8; i++)
                      DropdownMenuItem(value: i, child: Text('الربع $i')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _toQuarter = v;
                      _recompute();
                    });
                  },
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (_validationError != null)
          Text(
            _validationError!,
            style: const TextStyle(color: AppColors.error, fontSize: 12.5),
          )
        else if (_resolved != null)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3EE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_resolved!.recitationType.arabicLabel}: ${_resolved!.portionLabelAr}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  'عدد المقاطع: ${_resolved!.segments.length} • إجمالي الآيات: ${_resolved!.totalAyahs}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
