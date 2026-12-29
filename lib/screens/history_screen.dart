import 'package:material_ui/material_ui.dart';

import '../models/battery_snapshot.dart';
import '../theme/app_palette.dart';
import '../widgets/history_speed_chart.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.history,
    required this.palette,
    required this.onRefresh,
    required this.onClearHistory,
  });

  final BatteryHistory history;
  final AppPalette palette;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onClearHistory;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _range = '24h';
  DateTimeRange? _customRange;

  List<ChargingSample> _filteredSamples() {
    final now = DateTime.now();
    return widget.history.samples.where((s) {
      final dt = DateTime.fromMillisecondsSinceEpoch(s.timestampMs);
      return switch (_range) {
        '7d' => now.difference(dt).inDays < 7,
        '30d' => now.difference(dt).inDays < 30,
        'Custom' when _customRange != null =>
          !dt.isBefore(_customRange!.start) &&
              !dt.isAfter(_customRange!.end.add(const Duration(days: 1))),
        _ => now.difference(dt).inHours < 24,
      };
    }).toList();
  }

  List<ChargingSession> _filteredSessions() {
    final now = DateTime.now();
    return widget.history.sessions.where((s) {
      final dt = DateTime.fromMillisecondsSinceEpoch(s.startMs);
      return switch (_range) {
        '7d' => now.difference(dt).inDays < 7,
        '30d' => now.difference(dt).inDays < 30,
        'Custom' when _customRange != null =>
          !dt.isBefore(_customRange!.start) &&
              !dt.isAfter(_customRange!.end.add(const Duration(days: 1))),
        _ => now.difference(dt).inHours < 24,
      };
    }).toList();
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 90)),
      lastDate: now,
      initialDateRange: _customRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 3)),
            end: now,
          ),
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _range = 'Custom';
      });
    }
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m';
    return '${d.inSeconds}s';
  }

  String _formatSessionDate(int tsMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(tsMs);
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = dt.year == yesterday.year &&
        dt.month == yesterday.month &&
        dt.day == yesterday.day;
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour >= 12 ? 'PM' : 'AM';
    final prefix = isToday
        ? 'Today'
        : isYesterday
            ? 'Yesterday'
            : '${dt.day}/${dt.month}';
    return '$prefix, $hour12:$min $ap';
  }

  void _showAllSessions(List<ChargingSession> sessions) {
    final p = widget.palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, controller) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'All Charging Sessions (${sessions.length})',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await widget.onClearHistory();
                        },
                        child: Text('Clear', style: TextStyle(color: p.danger)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: sessions.isEmpty
                      ? Center(
                          child: Text(
                            'No sessions recorded yet.',
                            style: TextStyle(color: p.textMuted),
                          ),
                        )
                      : ListView.separated(
                          controller: controller,
                          padding: const EdgeInsets.all(16),
                          itemCount: sessions.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _buildSessionTile(sessions[i]),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final samples = _filteredSamples();
    final chargingSamples = samples.where((s) => s.isCharging).toList();
    final chartData = chargingSamples.isNotEmpty ? chargingSamples : samples;
    final sessions = _filteredSessions();

    final avgWatts = chartData.isEmpty
        ? 0.0
        : chartData.map((s) => s.powerWatts).reduce((a, b) => a + b) /
            chartData.length;
    final totalDuration = sessions.fold<Duration>(
      Duration.zero,
      (sum, s) => sum + s.duration,
    );

    return ColoredBox(
      color: p.bg,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.primary,
          onRefresh: widget.onRefresh,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;
              final chartCard = _buildChartCard(chartData);
              final statsRow = Row(
                children: [
                  Expanded(
                    child: _summaryTile(
                      Icons.bolt_rounded,
                      'Avg Speed',
                      '${avgWatts.toStringAsFixed(1)} W',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryTile(
                      Icons.schedule_rounded,
                      'Total Time',
                      _formatDuration(totalDuration),
                    ),
                  ),
                ],
              );
              final sessionsSection = _buildSessionsSection(sessions);

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Charging History',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  color: p.text,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Pick date range',
                              onPressed: _pickCustomRange,
                              icon: Icon(Icons.calendar_today_rounded,
                                  size: 20, color: p.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildRangeTabs(),
                        const SizedBox(height: 16),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  children: [
                                    chartCard,
                                    const SizedBox(height: 12),
                                    statsRow,
                                  ],
                                ),
                              ),
                              const SizedBox(width: 18),
                              Expanded(flex: 5, child: sessionsSection),
                            ],
                          )
                        else ...[
                          chartCard,
                          const SizedBox(height: 12),
                          statsRow,
                          const SizedBox(height: 18),
                          sessionsSection,
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildRangeTabs() {
    final p = widget.palette;
    return Row(
      children: [
        for (final label in const ['24h', '7d', '30d', 'Custom'])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(
                onTap: () {
                  if (label == 'Custom') {
                    _pickCustomRange();
                  } else {
                    setState(() => _range = label);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: _range == label ? p.primary : p.card,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _range == label ? p.primary : p.border,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _range == label
                            ? (p.isDark ? const Color(0xFF04140B) : Colors.white)
                            : p.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChartCard(List<ChargingSample> data) {
    final p = widget.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Charging Speed',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: p.text,
                ),
              ),
              const Spacer(),
              Text(
                '${data.length} pts',
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          HistorySpeedChart(samples: data, palette: p),
        ],
      ),
    );
  }

  Widget _summaryTile(IconData icon, String label, String value) {
    final p = widget.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.pillBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: p.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsSection(List<ChargingSession> sessions) {
    final p = widget.palette;
    final visible = sessions.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Recent Sessions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p.text,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => _showAllSessions(sessions),
              child: Text(
                'See all ›',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (visible.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Text(
              'No charging sessions recorded in this period yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
          )
        else
          for (final s in visible) ...[
            _buildSessionTile(s),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildSessionTile(ChargingSession s) {
    final p = widget.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: s.isActive ? p.primary.withValues(alpha: 0.5) : p.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.bolt_rounded,
              size: 20,
              color: p.isDark ? const Color(0xFF04140B) : Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.isActive
                      ? 'Active · ${_formatSessionDate(s.startMs)}'
                      : _formatSessionDate(s.startMs),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.speedLabel,
                  style: TextStyle(fontSize: 11.5, color: p.textMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${s.startPercent}% → ${s.endPercent}%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '≈ ${s.avgWatts.toStringAsFixed(1)} W',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
