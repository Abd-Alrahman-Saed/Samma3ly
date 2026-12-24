import 'package:flutter/material.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/features/online/relationships/widgets/online_students_hub_body.dart';

/// Unified Teacher **الطلاب (`/students`)** tab — driven strictly by active
/// invite-code-linked online students alongside the invite code card and
/// pending connection requests (Owner Product Decision 2026-12-24).
class StudentListScreen extends StatelessWidget {
  const StudentListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: OnlineStudentsHubBody(showHeaderTitle: true),
      ),
    );
  }
}
