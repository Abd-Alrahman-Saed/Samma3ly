import 'package:flutter/material.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/utils/date_utils.dart';
import 'package:quran_mobile/domain/entities/dashboard_data.dart';

/// Weekly attendance bar chart — custom-drawn bar row with full readable
/// Arabic weekday labels (no 2-letter truncation), percentage labels above
/// each bar, and warm gold highlight on the most recent day.
class AttendanceTrendChart extends StatelessWidget {
  final List<WeeklyAttendanceData> data;

  const AttendanceTrendChart({super.key, required this.data});

  static String _shortDayLabel(String fullDayName) {
    if (fullDayName.startsWith('ال') && fullDayName.length > 3) {
      return fullDayName.substring(2);
    }
    return fullDayName;
  }

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 132,
      child: Stack(
        children: [
          // Subtle horizontal reference gridlines behind the bars (0%, 50%, 100%)
          const Positioned.fill(
            top: 22,
            bottom: 24,
            child: IgnorePointer(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Divider(height: 1, thickness: 1, color: AppColors.dividerLight),
                  Divider(height: 1, thickness: 1, color: AppColors.dividerLight),
                  Divider(height: 1, thickness: 1, color: AppColors.dividerLight),
                ],
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < data.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        Text(
                          data[i].percent > 0
                              ? '${data[i].percent.toStringAsFixed(0)}%'
                              : '',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: i == data.length - 1
                                ? AppColors.accentText
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Semantics(
                            label:
                                '${AppDateUtils.weekDayName(data[i].date)}: ${data[i].percent.toStringAsFixed(0)}%',
                            child: ExcludeSemantics(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor:
                                      (data[i].percent.clamp(0, 100) / 100)
                                          .clamp(0.04, 1.0),
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    width: 18,
                                    decoration: BoxDecoration(
                                      color: data[i].percent <= 0
                                          ? AppColors.dividerLight
                                          : (i == data.length - 1
                                              ? AppColors.accent
                                              : AppColors.primary),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _shortDayLabel(
                              AppDateUtils.weekDayName(data[i].date),
                            ),
                            maxLines: 1,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
