import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/steps_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/mockup_ui.dart';
import '../config/app_config.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _fmt = NumberFormat('#,###');
  int _periodIndex = 0; // 0 semana, 1 mes

  Future<void> _refresh() async {
    final uid = context.read<AppAuthProvider>().appUser?.uid;
    if (uid != null) {
      await context.read<StepsProvider>().loadWeeklySteps(uid);
      if (_periodIndex == 1) {
        await context.read<StepsProvider>().loadMonthlySteps(uid);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final steps = context.watch<StepsProvider>();
    final chartData =
        _periodIndex == 0 ? steps.weeklySteps : steps.monthlySteps;
    final weekTotal = chartData.fold<int>(0, (s, d) => s + (d['steps'] as int));
    final weekGoal = _periodIndex == 0
        ? AppConfig.weeklyStepGoal
        : AppConfig.monthlyStepGoal;
    final goalPct =
        weekGoal > 0 ? ((weekTotal / weekGoal) * 100).clamp(0, 100).round() : 0;
    final weekAvg = chartData.isEmpty ? 0 : weekTotal ~/ chartData.length;
    final bestDay = chartData.isEmpty
        ? 0
        : chartData
            .map((d) => d['steps'] as int)
            .reduce((a, b) => a > b ? a : b);
    final maxSteps = chartData.isEmpty
        ? 1
        : chartData
            .map((d) => d['steps'] as int)
            .reduce((a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.lime,
          backgroundColor: AppColors.bgCard,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight - 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Mi progreso',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                fontFamily: 'Manrope',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 160,
                            child: PillToggle(
                              labels: const ['Semana', 'Mes'],
                              selectedIndex: _periodIndex,
                              onChanged: (i) async {
                                setState(() => _periodIndex = i);
                                final uid = auth.appUser?.uid;
                                if (uid != null && i == 1) {
                                  await context
                                      .read<StepsProvider>()
                                      .loadMonthlySteps(uid);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      MockupCard(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          children: [
                            ProgressRing(
                              progress: goalPct / 100,
                              size: 100,
                              strokeWidth: 10,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$goalPct%',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                      fontFamily: 'Manrope',
                                    ),
                                  ),
                                  Text(
                                    _periodIndex == 0
                                        ? 'Semanal'
                                        : 'Mensual',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textMuted,
                                      fontFamily: 'Manrope',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      MockupCard(
                        child: Column(
                          children: [
                            _statLine(
                              'Promedio diario',
                              '${_fmt.format(weekAvg)} pasos',
                              Icons.bar_chart_rounded,
                            ),
                            const Divider(color: AppColors.border, height: 20),
                            _statLine(
                              'Mejor día',
                              '${_fmt.format(bestDay)} pasos',
                              Icons.show_chart_rounded,
                            ),
                            const Divider(color: AppColors.border, height: 20),
                            _statLine(
                              'Pasos totales',
                              '${_fmt.format(weekTotal)} pasos',
                              null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _periodIndex == 0
                            ? 'Actividad semanal'
                            : 'Actividad mensual',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          fontFamily: 'Manrope',
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildActivityChart(chartData, maxSteps),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _statLine(String label, String value, IconData? icon) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: AppColors.lime, size: 18),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontFamily: 'Manrope',
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            fontFamily: 'Manrope',
          ),
        ),
      ],
    );
  }

  Widget _buildActivityChart(List<Map<String, dynamic>> data, int maxSteps) {
    final isWeek = _periodIndex == 0;
    final labels = isWeek
        ? weekDayLabelsEs()
        : List.generate(data.length, (i) => '${i + 1}');
    final todayIdx = isWeek ? DateTime.now().weekday - 1 : data.length - 1;

    if (data.isEmpty) {
      return MockupCard(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: const SizedBox(
          height: 160,
          child: Center(
            child: Text('Aún no hay datos.',
                style: TextStyle(color: AppColors.textMuted)),
          ),
        ),
      );
    }

    final double barWidth = isWeek ? 14.0 : 20.0;
    final double barSpacing = isWeek ? 0.0 : 24.0; // gap between each date
    final double chartWidth = isWeek
        ? double.infinity
        : (data.length * (barWidth + barSpacing) + 24).toDouble();

    Widget chart = BarChart(
      BarChartData(
        maxY: (maxSteps * 1.25).toDouble().clamp(1000, 999999),
        alignment:
            isWeek ? BarChartAlignment.spaceAround : BarChartAlignment.start,
        groupsSpace: barSpacing,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i >= 0 && i < data.length) {
                  final steps = data[i]['steps'] as int;
                  return Text(
                    formatStepsShort(steps),
                    style: TextStyle(
                      fontSize: 9,
                      color:
                          i == todayIdx ? AppColors.lime : AppColors.textMuted,
                      fontFamily: 'Manrope',
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i >= 0 && i < labels.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 10,
                        color: i == todayIdx
                            ? AppColors.lime
                            : AppColors.textMuted,
                        fontFamily: 'Manrope',
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        barGroups: List.generate(data.length, (i) {
          final steps = data[i]['steps'] as int;
          final highlight = i == todayIdx;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: steps.toDouble(),
                width: barWidth,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
                color: highlight ? AppColors.lime : AppColors.bgCardLight,
              ),
            ],
          );
        }),
      ),
    );

    return MockupCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: SizedBox(
        height: 160,
        child: isWeek
            ? chart
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: chartWidth, child: chart),
              ),
      ),
    );
  }
}
