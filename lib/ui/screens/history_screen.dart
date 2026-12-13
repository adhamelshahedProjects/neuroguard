import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../core/utils/date_formatters.dart';
import '../../models/scan_record.dart';
import '../../models/tumor_class.dart';
import '../../state/neuroguard_controller.dart';
import '../widgets/clinical_card.dart';

/// Filterable grid of previously analyzed MRI scans saved locally via `shared_preferences`.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});

  final NeuroGuardController controller;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  TumorClass? _classFilter;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Clear Scan History?'),
          content: const Text(
            'This permanently removes all locally saved MRI scan summaries from this device.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await widget.controller.clearHistory();
    }
  }

  Future<void> _exportRecord(ScanRecord record, String format) async {
    try {
      if (format == 'pdf') {
        final name = await widget.controller.exportPdf(record: record);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF report ready: $name')),
        );
      } else {
        final saved = await widget.controller.exportPng(record: record);
        if (!mounted || saved == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PNG summary exported: $saved')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final allRecords = widget.controller.history;
    final isCompact =
        MediaQuery.sizeOf(context).width < NeuroGuardConstants.compactBreakpoint;

    final filtered = allRecords.where((rec) {
      if (_classFilter != null && rec.predictedClass != _classFilter) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return rec.fileName.toLowerCase().contains(q) ||
            rec.predictedClass.label.toLowerCase().contains(q);
      }
      return true;
    }).toList(growable: false);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isCompact ? 16 : 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Scan History',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${allRecords.length} of ${NeuroGuardConstants.maxSavedScans} recent analyses stored locally on this device.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontSize: 13.5,
                            ),
                      ),
                    ],
                  ),
                  if (allRecords.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: _confirmClearAll,
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                      label: const Text('Clear History'),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              if (widget.controller.isLoadingHistory)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (allRecords.isEmpty)
                ClinicalCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 64),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        Icons.history_toggle_off_rounded,
                        size: 52,
                        color: c.textMuted,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'No Saved Scans Yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Analyzed MRI scans are automatically archived here with their segmentation masks for offline review and report export.',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => widget.controller
                            .setDestination(AppDestination.workspace),
                        icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                        label: const Text('Analyze First Scan'),
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
                // Search & class chip filter strip
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    SizedBox(
                      width: isCompact ? double.infinity : 290,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'Filter by filename or class…',
                          prefixIcon: const Icon(Icons.search, size: 19),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close, size: 17),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                          isDense: true,
                          filled: true,
                          fillColor: c.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: c.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: c.border),
                          ),
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        ChoiceChip(
                          label: Text('All (${allRecords.length})'),
                          selected: _classFilter == null,
                          onSelected: (_) => setState(() => _classFilter = null),
                        ),
                        ...TumorClass.values.map((tc) {
                          final count = allRecords
                              .where((r) => r.predictedClass == tc)
                              .length;
                          return ChoiceChip(
                            label: Text('${tc.label} ($count)'),
                            selected: _classFilter == tc,
                            onSelected: (_) => setState(
                              () => _classFilter = _classFilter == tc ? null : tc,
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                if (filtered.isEmpty)
                  ClinicalCard(
                    padding: const EdgeInsets.all(36),
                    child: Center(
                      child: Text(
                        'No saved scans match the active filter.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final int cols = constraints.maxWidth >= 1060
                          ? 3
                          : constraints.maxWidth >= 660
                              ? 2
                              : 1;
                      const double gap = 14;
                      final double cardWidth =
                          (constraints.maxWidth - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: filtered.map((record) {
                          return SizedBox(
                            width: cardWidth,
                            child: _HistoryRecordCard(
                              record: record,
                              onOpen: () =>
                                  widget.controller.openHistoryRecord(record),
                              onDelete: () =>
                                  widget.controller.deleteHistoryRecord(record.id),
                              onExportPdf: () => _exportRecord(record, 'pdf'),
                              onExportPng: () => _exportRecord(record, 'png'),
                            ),
                          );
                        }).toList(growable: false),
                      );
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryRecordCard extends StatelessWidget {
  const _HistoryRecordCard({
    required this.record,
    required this.onOpen,
    required this.onDelete,
    required this.onExportPdf,
    required this.onExportPng,
  });

  final ScanRecord record;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final VoidCallback onExportPdf;
  final VoidCallback onExportPng;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final tc = record.predictedClass;
    final tone = tc.semanticColor(c);

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(14),
      child: ClinicalCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Thumbnail with top class overlay chip
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              child: Container(
                height: 170,
                color: c.viewerBackdrop,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Image.memory(
                      record.decodeImageBytes(),
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: tone.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${tc.label} · ${record.topConfidencePercent.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: PopupMenuButton<String>(
                        icon: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: const BoxDecoration(
                            color: Color(0xAA050D1A),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.more_vert,
                            size: 17,
                            color: Colors.white,
                          ),
                        ),
                        onSelected: (action) {
                          switch (action) {
                            case 'open':
                              onOpen();
                            case 'pdf':
                              onExportPdf();
                            case 'png':
                              onExportPng();
                            case 'delete':
                              onDelete();
                          }
                        },
                        itemBuilder: (context) => const <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'open',
                            child: Text('Open in Viewer'),
                          ),
                          PopupMenuItem<String>(
                            value: 'pdf',
                            child: Text('Export PDF Report'),
                          ),
                          PopupMenuItem<String>(
                            value: 'png',
                            child: Text('Export PNG Card'),
                          ),
                          PopupMenuDivider(),
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Text('Delete Record'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    record.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DateFormatters.clinicalTimestamp(record.analyzedAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.8,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      _MiniStat(
                        label: 'Area',
                        value: '${record.relativeAreaPercent.toStringAsFixed(2)}%',
                      ),
                      const SizedBox(width: 14),
                      _MiniStat(
                        label: 'Pixels',
                        value: '${record.activeMaskPixels}',
                      ),
                      const SizedBox(width: 14),
                      _MiniStat(
                        label: 'Latency',
                        value: '${record.latencyMs} ms',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: c.textMuted,
            fontSize: 9.8,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: c.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
