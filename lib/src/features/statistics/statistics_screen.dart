import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:muno/src/core/core.dart';

/// Statistics tab — reference "financial_statistics" layout (donut by
/// category + expense trend bars) with a Daily/Weekly/Monthly segment.
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final statisticsAsync = ref.watch(statisticsProvider);
    final mode = ref.watch(statisticsModeProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final profileName = profile?.name ?? l10n.friendName;

    return MunoTabScaffold(
      bar: MunoTopBar(
        section: l10n.navStats,
        avatarInitials: profileName,
        avatarPhotoUrl: profile?.photoUrl,
        onAvatarTap: () => context.go('/profile'),
      ),
      child: statisticsAsync.when(
        data: (data) => _buildContent(context, data, mode),
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, st) => _buildError(context, e),
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: c.outline),
            const SizedBox(height: 16),
            Text(l10n.failedLoadStatistics, style: munoHeadline(18, c.onSurface)),
            const SizedBox(height: 6),
            Text('$error', textAlign: TextAlign.center, style: munoBody(13, c.onSurfaceVariant)),
            const SizedBox(height: 20),
            MunoPrimaryButton(
              label: l10n.retry,
              onPressed: () => ref.read(statisticsProvider.notifier).refresh(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, StatisticsData? data, StatisticsMode mode) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);

    if (data == null) {
      return ListView(
        padding: kMunoTabPadding,
        children: [
          _titleRow(l10n, c, mode),
          const SizedBox(height: 16),
          MunoCard(
            child: Column(
              children: [
                Icon(Icons.lock_outline_rounded, size: 40, color: c.outline),
                const SizedBox(height: 12),
                Text(l10n.notLoggedIn, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                const SizedBox(height: 16),
                MunoPrimaryButton(label: l10n.signIn, onPressed: () => context.go('/login')),
              ],
            ),
          ),
        ],
      );
    }

    if (data.isEmpty) {
      return ListView(
        padding: kMunoTabPadding,
        children: [
          _titleRow(l10n, c, mode),
          const SizedBox(height: 14),
          MunoSegment(
            labels: [l10n.daily, l10n.weekly, l10n.monthly],
            selectedIndex: _modeIndex(mode),
            onChanged: (i) => ref.read(statisticsProvider.notifier).setMode(_modeFromIndex(i)),
          ),
          const SizedBox(height: 16),
          EmptyState(
            message: l10n.noExpensesInPeriod,
            icon: Icons.bar_chart_outlined,
          ),
        ],
      );
    }

    return ListView(
      padding: kMunoTabPadding,
      children: [
        _titleRow(l10n, c, mode),
        const SizedBox(height: 14),
        MunoSegment(
          labels: [l10n.daily, l10n.weekly, l10n.monthly],
          selectedIndex: _modeIndex(mode),
          onChanged: (i) => ref.read(statisticsProvider.notifier).setMode(_modeFromIndex(i)),
        ),
        const SizedBox(height: 16),
        _summaryCard(l10n, c, data, mode),
        const SizedBox(height: 16),
        _barChartCard(context, c, data, mode),
        const SizedBox(height: 16),
        _donutCard(context, c, data),
      ],
    );
  }

  // ---- Header ---------------------------------------------------------------
  Widget _titleRow(AppLocalizations l10n, MunoColors c, StatisticsMode mode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.financialStatistics, style: munoHeadline(24, c.onSurface)),
        const SizedBox(height: 2),
        Text(_periodLabel(l10n, mode), style: munoBody(13, c.onSurfaceVariant)),
      ],
    );
  }

  String _periodLabel(AppLocalizations l10n, StatisticsMode mode) {
    switch (mode) {
      case StatisticsMode.daily:
        return l10n.last7Days;
      case StatisticsMode.weekly:
        return l10n.last8Weeks;
      case StatisticsMode.monthly:
        return l10n.last12Months;
    }
  }

  int _modeIndex(StatisticsMode mode) {
    switch (mode) {
      case StatisticsMode.daily:
        return 0;
      case StatisticsMode.weekly:
        return 1;
      case StatisticsMode.monthly:
        return 2;
    }
  }

  StatisticsMode _modeFromIndex(int index) {
    switch (index) {
      case 0:
        return StatisticsMode.daily;
      case 1:
        return StatisticsMode.weekly;
      default:
        return StatisticsMode.monthly;
    }
  }

  // ---- Summary --------------------------------------------------------------
  Widget _summaryCard(AppLocalizations l10n, MunoColors c, StatisticsData data, StatisticsMode mode) {
    return MunoCard(
      radius: MunoSizes.radiusHero,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.totalExpense, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.format(data.totalExpense),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: munoHeadline(24, c.onSurface),
                ),
                const SizedBox(height: 4),
                Text(l10n.period(_periodLabel(l10n, mode)), style: munoBody(12, c.onSurfaceVariant)),
              ],
            ),
          ),
          MunoIconBadge(
            icon: Icons.pie_chart_rounded,
            background: c.blueSoft,
            foreground: c.blue,
            size: 44,
          ),
        ],
      ),
    );
  }

  // ---- Trend bars -----------------------------------------------------------
  Widget _barChartCard(BuildContext context, MunoColors c, StatisticsData data, StatisticsMode mode) {
    final l10n = AppLocalizations.of(context);
    final slots = data.timeSlotExpenses;
    final maxAmount = slots.fold<double>(0, (m, s) => s.amount > m ? s.amount : m);
    final total = slots.fold<double>(0, (sum, s) => sum + s.amount);
    final avg = slots.isEmpty ? 0.0 : total / slots.length;
    final yMax = _niceMax(maxAmount);
    final yInterval = yMax / 4;
    final barWidth = _barWidthForCount(slots.length);

    return MunoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.expenseTrend, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(_trendSubtitle(l10n, mode), style: munoBody(13, c.onSurface, weight: FontWeight.w600)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(l10n.average, style: munoBody(10, c.onSurfaceVariant)),
                  Text(CurrencyFormatter.format(avg), style: munoBody(12, c.blue, weight: FontWeight.w700)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: yMax,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => c.ink,
                    tooltipRoundedRadius: 10,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final slot = slots[groupIndex];
                      return BarTooltipItem(
                        '${_tooltipLabel(slot, mode)}\n${CurrencyFormatter.format(rod.toY)}',
                        munoBody(12, c.onInk, weight: FontWeight.w600),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= slots.length) return const SizedBox.shrink();
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(
                            _axisLabel(slots[index], mode),
                            maxLines: 1,
                            overflow: TextOverflow.visible,
                            style: munoBody(10, c.onSurfaceVariant, weight: FontWeight.w500),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: yInterval,
                      getTitlesWidget: (value, meta) {
                        if (value <= 0) return const SizedBox.shrink();
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6,
                          child: Text(
                            _compactRupiah(value, l10n),
                            style: munoBody(10, c.onSurfaceVariant),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border(
                    bottom: BorderSide(color: c.border, width: 1),
                    left: BorderSide(color: c.border, width: 1),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: yInterval,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: c.border.withValues(alpha: 0.4),
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                barGroups: slots.asMap().entries.map((entry) {
                  final index = entry.key;
                  final slot = entry.value;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: slot.amount,
                        color: _categoryColor(c, index),
                        width: barWidth,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: yMax,
                          color: c.surfaceContainer.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          if (_periodCaption(slots, mode).isNotEmpty) ...[
            const SizedBox(height: 10),
            Center(
              child: Text(
                _periodCaption(slots, mode),
                textAlign: TextAlign.center,
                style: munoBody(11, c.onSurfaceVariant),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _trendSubtitle(AppLocalizations l10n, StatisticsMode mode) {
    switch (mode) {
      case StatisticsMode.daily:
        return l10n.perDay;
      case StatisticsMode.weekly:
        return l10n.perWeek;
      case StatisticsMode.monthly:
        return l10n.perMonth;
    }
  }

  // ---- Donut + legend ---------------------------------------------------------
  Widget _donutCard(BuildContext context, MunoColors c, StatisticsData data) {
    final l10n = AppLocalizations.of(context);
    return MunoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.expensesPerCategory, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)),
          const SizedBox(height: 16),
          Center(
            child: SizedBox(
              height: 190,
              width: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sections: data.categoryExpenses.asMap().entries.map((entry) {
                        final cat = entry.value;
                        return PieChartSectionData(
                          color: _categoryColor(c, entry.key),
                          value: cat.amount,
                          radius: 52,
                          title: '',
                        );
                      }).toList(),
                      centerSpaceRadius: 48,
                      sectionsSpace: 2,
                      startDegreeOffset: -90,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          CurrencyFormatter.format(data.totalExpense),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: munoHeadline(15, c.onSurface),
                        ),
                        const SizedBox(height: 2),
                        Text(l10n.total, style: munoBody(10, c.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ..._bottomLegendRows(c, data),
        ],
      ),
    );
  }



  List<Widget> _bottomLegendRows(MunoColors c, StatisticsData data) {
    final rows = <Widget>[];
    for (var i = 0; i < data.categoryExpenses.length; i++) {
      final cat = data.categoryExpenses[i];
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: _categoryColor(c, i), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cat.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: munoBody(13, c.onSurface, weight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CurrencyFormatter.format(cat.amount),
                    style: munoBody(13, c.onSurface, weight: FontWeight.w700),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${cat.percentage.toStringAsFixed(1)}%',
                    style: munoBody(11, c.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: cat.percentage.clamp(0, 100) / 100,
                  minHeight: 6,
                  backgroundColor: c.surfaceContainer,
                  valueColor: AlwaysStoppedAnimation(_categoryColor(c, i)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }

  // ---- Chart helpers ----------------------------------------------------------
  double _niceMax(double maxAmount) {
    if (maxAmount <= 0) return 100000; // sensible default (100rb) when empty
    final padded = maxAmount * 1.25;
    // Round up to a "nice" step so Y labels land on clean numbers.
    const steps = [1000, 2000, 5000, 10000, 20000, 25000, 50000, 100000, 200000, 250000, 500000, 1000000, 2000000, 5000000, 10000000];
    final rawStep = padded / 4;
    for (final s in steps) {
      if (s >= rawStep) return (s * 4).toDouble();
    }
    // For very large values, round to nearest million.
    final step = (rawStep / 1000000).ceil() * 1000000;
    return (step * 4).toDouble();
  }

  double _barWidthForCount(int count) {
    if (count <= 7) return 18;
    if (count <= 8) return 16;
    return 12; // monthly (12 bars) stays readable on small screens
  }

  String _axisLabel(TimeSlotExpenseData slot, StatisticsMode mode) {
    switch (mode) {
      case StatisticsMode.daily:
        return slot.label;
      case StatisticsMode.weekly:
        return slot.label; // "d Mon"
      case StatisticsMode.monthly:
        return _monthShort(slot.slotStart.month);
    }
  }

  String _tooltipLabel(TimeSlotExpenseData slot, StatisticsMode mode) {
    switch (mode) {
      case StatisticsMode.daily:
        return '${slot.label}, ${slot.slotStart.day} ${_monthShort(slot.slotStart.month)} ${slot.slotStart.year}';
      case StatisticsMode.weekly:
        final end = slot.slotEnd;
        return '${slot.slotStart.day} ${_monthShort(slot.slotStart.month)} - ${end.day} ${_monthShort(end.month)} ${end.year}';
      case StatisticsMode.monthly:
        return '${_monthFull(slot.slotStart.month)} ${slot.slotStart.year}';
    }
  }

  String _periodCaption(List<TimeSlotExpenseData> slots, StatisticsMode mode) {
    if (slots.isEmpty) return '';
    if (mode != StatisticsMode.monthly) {
      final first = slots.first.slotStart;
      final last = slots.last.slotStart;
      if (first.year == last.year) return '${first.year}';
      return '${first.year}–${last.year}';
    }
    // Group consecutive months by year: "Sep–Des 2025 · Jan–Agu 2026"
    final byYear = <int, List<int>>{};
    for (final s in slots) {
      byYear.putIfAbsent(s.slotStart.year, () => []).add(s.slotStart.month);
    }
    final years = byYear.keys.toList()..sort();
    return years.map((y) {
      final months = byYear[y]!..sort();
      final start = _monthShort(months.first);
      final end = _monthShort(months.last);
      final range = start == end ? start : '$start–$end';
      return '$range $y';
    }).join(' · ');
  }

  String _monthShort(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return months[month - 1];
  }

  String _monthFull(int month) {
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return months[month - 1];
  }

  String _compactRupiah(double value, AppLocalizations l10n) {
    if (value <= 0) return '0';
    if (value >= 1000000000) {
      final v = value / 1000000000;
      return '${_trimNumber(v)}M';
    }
    if (value >= 1000000) {
      final v = value / 1000000;
      return '${_trimNumber(v)}${l10n.compactMillion}';
    }
    if (value >= 1000) {
      final v = value / 1000;
      return '${_trimNumber(v)}${l10n.compactThousand}';
    }
    return value.toStringAsFixed(0);
  }

  String _trimNumber(double v) {
    if (v >= 100) return v.toStringAsFixed(0);
    if (v >= 10) return v.toStringAsFixed(v % 1 == 0 ? 0 : 1);
    return v.toStringAsFixed(v % 1 == 0 ? 0 : 1);
  }

  Color _categoryColor(MunoColors c, int index) {
    final palette = <Color>[
      c.blue,
      c.green,
      c.sky,
      c.red,
      const Color(0xFFFFA726),
      const Color(0xFF7C4DFF),
      const Color(0xFF26C6DA),
      const Color(0xFFEC407A),
      const Color(0xFF66BB6A),
    ];
    return palette[index % palette.length];
  }
}