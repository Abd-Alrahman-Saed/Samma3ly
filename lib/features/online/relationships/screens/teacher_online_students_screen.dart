import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../widgets/online_students_hub_body.dart';

/// Backward-safe wrapper for `/online/teacher/students` deep links (e.g.,
/// `connection_requested` notifications), sharing the exact unified
/// [OnlineStudentsHubBody] used by `/students`.
class TeacherOnlineStudentsScreen extends StatelessWidget {
  const TeacherOnlineStudentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(title: const Text('الطلاب وكود الدعوة')),
      body: const OnlineStudentsHubBody(showHeaderTitle: false),
    );
  }
}
