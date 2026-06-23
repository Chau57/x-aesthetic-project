import 'package:flutter/material.dart';

import '../../domain/entities/captured_photo.dart';
import '../../domain/entities/photo_context.dart';
import '../shared/x_theme.dart';
import '../shared/x_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return XScopeBuilder(
      builder: (context, app) {
        final photos = app.photos;
        final stats = _ProgressStats.fromPhotos(photos);
        return XBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 132),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DashboardHeader(),
                  const SizedBox(height: 4),
                  _WeeklyScoreCard(stats: stats),
                  const SizedBox(height: 18),
                  const _SectionTitle(title: 'Cải thiện theo yếu tố'),
                  const SizedBox(height: 10),
                  _FactorGrid(stats: stats),
                  const SizedBox(height: 18),
                  const _SectionTitle(title: 'Cần luyện thêm'),
                  const SizedBox(height: 10),
                  _NeedPracticeCard(stats: stats),
                  const SizedBox(height: 18),
                  _SectionTitle(
                      title: 'Ảnh gần đây',
                      action: photos.isEmpty ? null : '${photos.length} ảnh'),
                  const SizedBox(height: 10),
                  if (photos.isEmpty)
                    XCard(
                      child: Text(
                        'Chưa có ảnh nào trong thư viện ứng dụng. Hãy chụp, đánh giá và lưu ảnh để dashboard cập nhật dữ liệu thật.',
                        style: TextStyle(
                            color: context.x.muted,
                            height: 1.4,
                            fontWeight: FontWeight.w700),
                      ),
                    )
                  else
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: photos.take(8).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) => SizedBox(
                            width: 86,
                            child: PhotoThumbnail(photo: photos[index])),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProgressStats {
  final List<CapturedPhoto> photos;
  final int totalPhotos;
  final int weekPhotos;
  final double weekAverage;
  final double previousWeekAverage;
  final double delta;
  final Map<String, double> metricAverages;
  final Map<String, double> metricDeltas;
  final Map<PhotoContext, int> contextCounts;
  final List<double> chartValues;
  final String needPracticeMetric;
  final double needPracticeScore;

  const _ProgressStats({
    required this.photos,
    required this.totalPhotos,
    required this.weekPhotos,
    required this.weekAverage,
    required this.previousWeekAverage,
    required this.delta,
    required this.metricAverages,
    required this.metricDeltas,
    required this.contextCounts,
    required this.chartValues,
    required this.needPracticeMetric,
    required this.needPracticeScore,
  });

  factory _ProgressStats.fromPhotos(List<CapturedPhoto> photos) {
    final now = DateTime.now();
    final weekStart = now.subtract(const Duration(days: 7));
    final previousWeekStart = now.subtract(const Duration(days: 14));
    final week = photos
        .where((photo) =>
            photo.createdAt.isAfter(weekStart) && photo.hasEvaluation)
        .toList();
    final previousWeek = photos
        .where((photo) =>
            photo.createdAt.isAfter(previousWeekStart) &&
            photo.createdAt.isBefore(weekStart) &&
            photo.hasEvaluation)
        .toList();

    final weekAverage = _average(week.map((photo) => photo.score));
    final previousAverage = _average(previousWeek.map((photo) => photo.score));

    final coreMetrics = ['Ánh sáng', 'Bố cục', 'Chủ thể', 'Hậu cảnh'];
    final metricAverages = <String, double>{};
    final metricDeltas = <String, double>{};

    for (final key in coreMetrics) {
      final thisWeekVals = week.map((photo) => photo.metrics[key]).whereType<double>().toList();
      final prevWeekVals = previousWeek.map((photo) => photo.metrics[key]).whereType<double>().toList();

      final thisWeekAvg = thisWeekVals.isEmpty ? 0.0 : thisWeekVals.reduce((a, b) => a + b) / thisWeekVals.length;
      final prevWeekAvg = prevWeekVals.isEmpty ? 0.0 : prevWeekVals.reduce((a, b) => a + b) / prevWeekVals.length;

      final allVals = photos.map((photo) => photo.metrics[key]).whereType<double>().toList();
      metricAverages[key] = allVals.isEmpty ? 0.0 : allVals.reduce((a, b) => a + b) / allVals.length;
      metricDeltas[key] = prevWeekAvg == 0 ? 0.0 : thisWeekAvg - prevWeekAvg;
    }

    final contextCounts = <PhotoContext, int>{};
    for (final photo in photos.where((photo) => photo.hasEvaluation)) {
      final context = photo.evaluation.contextAnalysis.resolvedContext;
      contextCounts[context] = (contextCounts[context] ?? 0) + 1;
    }

    var needKey = 'Hậu cảnh';
    var needValue = metricAverages[needKey] ?? 0.0;
    for (final key in coreMetrics) {
      final val = metricAverages[key] ?? 0.0;
      if (val > 0.0 && (needValue == 0.0 || val < needValue)) {
        needKey = key;
        needValue = val;
      }
    }

    final chart = List<double>.generate(7, (index) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: 6 - index));
      final next = day.add(const Duration(days: 1));
      final dayPhotos = photos.where((photo) =>
          photo.createdAt.isAfter(day) &&
          photo.createdAt.isBefore(next) &&
          photo.hasEvaluation);
      return _average(dayPhotos.map((photo) => photo.score));
    });

    return _ProgressStats(
      photos: photos,
      totalPhotos: photos.length,
      weekPhotos: week.length,
      weekAverage: weekAverage,
      previousWeekAverage: previousAverage,
      delta: previousAverage == 0 ? 0 : weekAverage - previousAverage,
      metricAverages: metricAverages,
      metricDeltas: metricDeltas,
      contextCounts: contextCounts,
      chartValues: chart.every((value) => value == 0)
          ? const [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
          : chart,
      needPracticeMetric: needKey,
      needPracticeScore: needValue,
    );
  }

  static double _average(Iterable<double> values) {
    final list = values.where((value) => value > 0).toList();
    if (list.isEmpty) {
      return 0;
    }
    return list.reduce((a, b) => a + b) / list.length;
  }
}

class _DashboardHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.x;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(width: 40), // spacer to center title
          Text(
            'Tiến bộ',
            style: TextStyle(
                color: tokens.text, fontSize: 21, fontWeight: FontWeight.w900),
          ),
          IconButton(
            onPressed: () => AppSnack.show(context, 'Không có thông báo mới.'),
            icon: Icon(Icons.notifications_none_rounded, color: tokens.text),
            style: IconButton.styleFrom(
              backgroundColor: tokens.isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.white.withValues(alpha: 0.55),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyScoreCard extends StatelessWidget {
  final _ProgressStats stats;

  const _WeeklyScoreCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final tokens = context.x;
    final hasData = stats.weekAverage > 0;
    return XCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Điểm trung bình tuần này',
              style: TextStyle(
                  color: tokens.text, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    hasData
                        ? stats.weekAverage.toStringAsFixed(1)
                        : '--',
                    style: TextStyle(
                        color: tokens.primary,
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        height: 1),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                      color: tokens.primarySoft,
                      borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    hasData
                        ? '${stats.delta >= 0 ? '↑' : '↓'} ${stats.delta.abs().toStringAsFixed(1)} so với tuần trước'
                        : '${stats.totalPhotos} ảnh đã lưu',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: tokens.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${stats.weekPhotos} ảnh được đánh giá trong 7 ngày qua',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: tokens.muted, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          XLineChart(values: stats.chartValues),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
                .map((day) => Text(day,
                    style: TextStyle(
                        color: tokens.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _FactorGrid extends StatelessWidget {
  final _ProgressStats stats;

  const _FactorGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final tokens = context.x;
    
    // Sort by metric deltas, fallback to sorting by averages
    final entries = stats.metricDeltas.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        if (cmp != 0) return cmp;
        return (stats.metricAverages[b.key] ?? 0.0)
            .compareTo(stats.metricAverages[a.key] ?? 0.0);
      });
      
    final displayMetrics = entries.take(3).toList();
    if (displayMetrics.isEmpty) {
      displayMetrics.addAll([
        const MapEntry('Ánh sáng', 0.0),
        const MapEntry('Chủ thể', 0.0),
        const MapEntry('Bố cục', 0.0),
      ]);
    }

    return Row(
      children: displayMetrics.map((entry) {
        final metric = entry.key;
        final delta = stats.metricDeltas[metric] ?? 0.0;
        
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: XCard(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              radius: 18,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_iconForMetric(metric), color: tokens.primary, size: 20),
                  const SizedBox(height: 6),
                  Text(
                    metric,
                    style: TextStyle(
                        color: tokens.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    delta >= 0 ? '+${delta.toStringAsFixed(1)}' : delta.toStringAsFixed(1),
                    style: TextStyle(
                        color: delta >= 0 ? tokens.positive : XColors.orange,
                        fontWeight: FontWeight.w900,
                        fontSize: 18),
                  ),
                  Text(
                    'so với tuần trước',
                    style: TextStyle(
                        color: tokens.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

IconData _iconForMetric(String metric) {
  switch (metric) {
    case 'Ánh sáng':
    case 'Dải sáng':
      return Icons.wb_sunny_outlined;
    case 'Cân bằng':
    case 'Đường chân trời':
    case 'Đường thẳng':
    case 'Phối cảnh':
      return Icons.straighten_rounded;
    case 'Tương phản':
    case 'Vùng sáng':
    case 'Chi tiết tối':
      return Icons.contrast_rounded;
    case 'Màu sắc':
      return Icons.palette_outlined;
    case 'Bố cục':
    case 'Đối xứng':
    case 'Đường dẫn':
      return Icons.grid_on_rounded;
    case 'Chủ thể':
    case 'Khoảnh khắc':
      return Icons.center_focus_strong_rounded;
    case 'Hậu cảnh':
    case 'Nền':
    case 'Nền mờ':
      return Icons.layers_outlined;
    case 'Chiều sâu':
      return Icons.landscape_outlined;
    case 'HDR':
      return Icons.hdr_strong_rounded;
    default:
      return Icons.auto_graph_rounded;
  }
}

class _NeedPracticeCard extends StatelessWidget {
  final _ProgressStats stats;

  const _NeedPracticeCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final tokens = context.x;
    final hasData = stats.needPracticeScore > 0;
    return XCard(
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
                color: XColors.orange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16)),
            child: Icon(_iconForMetric(stats.needPracticeMetric),
                color: XColors.orange, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(hasData ? stats.needPracticeMetric : 'Chưa đủ dữ liệu',
                    style: TextStyle(
                        color: tokens.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5)),
                const SizedBox(height: 3),
                Text(
                    hasData
                        ? 'Điểm trung bình'
                        : 'Hãy đánh giá thêm ảnh để tạo lộ trình.',
                    style: TextStyle(
                        color: tokens.muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5)),
              ],
            ),
          ),
          if (hasData) ...[
            Text(
              stats.needPracticeScore.toStringAsFixed(1),
              style: const TextStyle(
                  color: XColors.orange,
                  fontWeight: FontWeight.w900,
                  fontSize: 26),
            ),
            const SizedBox(width: 12),
          ],
          Icon(Icons.chevron_right_rounded, color: tokens.muted),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? action;

  const _SectionTitle({required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    final tokens = context.x;
    return Row(
      children: [
        Expanded(
            child: Text(title,
                style: TextStyle(
                    color: tokens.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w900))),
        if (action != null)
          Text(action!,
              style: TextStyle(
                  color: tokens.primary, fontWeight: FontWeight.w900)),
      ],
    );
  }
}
