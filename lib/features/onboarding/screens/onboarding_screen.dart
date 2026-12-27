import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/features/onboarding/data/tutorial_store.dart';

class _GuideSection {
  const _GuideSection({
    required this.icon,
    required this.accentColor,
    required this.tag,
    required this.title,
    required this.description,
    required this.bullets,
  });

  final IconData icon;
  final Color accentColor;
  final String tag;
  final String title;
  final String description;
  final List<String> bullets;
}

const List<_GuideSection> _teacherGuideSections = [
  _GuideSection(
    icon: Icons.group_add_rounded,
    accentColor: AppColors.primary,
    tag: 'البداية والربط',
    title: 'ربط الطلاب وإدارة الحلقات',
    description:
        'أنشئ كود دعوة خاص بك لربط طلابك أونلاين بسهولة، وأدر حلقاتك وجداولك اليومية من مكان واحد.',
    bullets: [
      'ولّد كود دعوة من 8 حروف وشاركه مع الطالب للانضمام لحلقتك فوراً.',
      'أدر الحلقات الجماعية والجداول الأسبوعية وقائمة المراجعة المستحقة.',
      'يمكنك التبديل بين وضع المعلم والطالب لو مفعّل الدورين على نفس الحساب.',
    ],
  ),
  _GuideSection(
    icon: Icons.mic_rounded,
    accentColor: Color(0xFF0F766E),
    tag: 'التسميع الصوتي',
    title: 'المهام وصندوق التسميعات والملاحظات الصوتية',
    description:
        'أرسل مهام التسميع وقيّم تسجيلات طلابك بدقة مع ملاحظات مرتبطة بالثانية وملاحظة صوتية بصوتك.',
    bullets: [
      'أرسل مهام حفظ جديد أو مراجعة (بالصفحات أو السور والآيات أو الأرباع).',
      'استمع لتسجيل الطالب وأضف ملاحظات تجويد وحفظ مرتبطة بتوقيت محدد في التسجيل.',
      'سجّل ملاحظة صوتية مباشرة داخل التقييم ليسمع الطالب تصحيح النطق والتجويد بصوتك.',
    ],
  ),
  _GuideSection(
    icon: Icons.call_rounded,
    accentColor: Color(0xFF1D4ED8),
    tag: 'تقييم المكالمات',
    title: 'التقييم المباشر للمكالمات الحية (Live)',
    description:
        'سمّعت لطالبك في مكالمة مباشرة؟ سجّل تقييمه الفوري بدون الحاجة لرفع تسجيل صوتي.',
    bullets: [
      'اختر الطالب والورد (حفظ جديد أو مراجعة) وسجّل درجات الحفظ والتجويد والطلاقة والدقة.',
      'حدّد النتيجة (اجتاز / يُعاد) مع الملاحظات النصية، ويُحسب تلقائياً في سلسلة مواظبة الطالب.',
      'يصل للطالب إشعار فوري بتفاصيل تقييم المكالمة ويُحفظ في سجل تسميعاته.',
    ],
  ),
  _GuideSection(
    icon: Icons.emoji_events_rounded,
    accentColor: Color(0xFFB45309),
    tag: 'التحفيز والمنافسة',
    title: 'ترتيب الحلقة (Leaderboard) وسلاسل المواظبة',
    description:
        'تابع تفاعل طلابك والتزامهم اليومي من خلال لوحة شرف موحّدة للحلقة.',
    bullets: [
      'ترتيب تلقائي لطلابك حسب سلسلة المواظبة اليومية (Streak)، متوسط التقييم، والأجزاء المحفوظة.',
      'تابع أطول سلسلة مواظبة وعدد التسميعات المقيّمة لكل طالب بلمحة سريعة.',
      'حدّث عدد الأجزاء المحفوظة لأي طالب مباشرة من ملفه أو بورتفوليو الإنجازات.',
    ],
  ),
  _GuideSection(
    icon: Icons.military_tech_rounded,
    accentColor: Color(0xFF7C3AED),
    tag: 'الشارات والتكريم',
    title: 'الشارات وبورتفوليو إنجازات الطالب',
    description:
        'كرّم طلابك بشارات تحفيزية خاصة وتابع شارات المواظبة التي يفتحونها تلقائياً.',
    bullets: [
      '12 شارة تكريم للمعلم (مثل: ملك التجويد، أسد التسميع، نجم الحلقة، وحش التلاوة...) مع إمكانية إضافة رسالة تشجيعية.',
      '6 شارات مواظبة تلقائية تُفتح للطالب عند 3، 7، 14، 30، 60، و100 يوم متتالي.',
      'استعرض بورتفوليو كل طالب لمتابعة شاراته ومستواه وتقدمه الكامل.',
    ],
  ),
  _GuideSection(
    icon: Icons.notifications_active_rounded,
    accentColor: Color(0xFFEA580C),
    tag: 'الإشعارات الذكية',
    title: 'إشعارات وتذكيرات ذكية على مقاسك',
    description:
        'تذكيرات ودودة لا تزعجك أبداً — تصلك فقط عندما يكون هناك تسميعات تنتظر تقييمك فعلاً.',
    bullets: [
      'إشعارات فورية باسم الطالب والورد فور وصول أي تسميع جديد.',
      'خصّص وقت وأيام تذكيرات التقييم والمنطقة الزمنية من الإعدادات ← إعدادات الإشعارات الذكية.',
      'تنبيهات بالعدد الحقيقي للتسميعات المعلقة، وتهنئة تلقائية فور إنهائك كل التقييمات.',
    ],
  ),
];

const List<_GuideSection> _studentGuideSections = [
  _GuideSection(
    icon: Icons.link_rounded,
    accentColor: AppColors.primary,
    tag: 'الانضمام للحلقة',
    title: 'اربط حسابك بمعلمك في ثوانٍ',
    description:
        'احصل على كود الدعوة من معلمك وأدخله في التطبيق لتبدأ رحلة التسميع والمتابعة السحابية.',
    bullets: [
      'أدخل كود الدعوة المكون من 8 حروف من الشاشة الرئيسية أو صفحة حسابي.',
      'بعد موافقة معلمك، تصلك مهامك وتظهر لك لوحة الشرف وبورتفوليو إنجازاتك.',
    ],
  ),
  _GuideSection(
    icon: Icons.mic_none_rounded,
    accentColor: Color(0xFF0F766E),
    tag: 'التسميع والمهام',
    title: 'سجّل وردك وأرسله لمعلمك بسهولة',
    description:
        'اختر ورد الحفظ أو المراجعة، سجّل تلاوتك بصوت واضح، وتابع حالة كل تسميع لحظة بلحظة.',
    bullets: [
      'حدّد نوع التسميع (حفظ جديد أو مراجعة) والورد بالصفحات أو السور والآيات أو الأرباع.',
      'تابع المهام المطلوبة من معلمك ومواعيد تسليمها من تبويب المهام.',
      'احصل على تنبيه فوري إذا طلب معلمك إعادة تسميع ورد معيّن لتحسينه.',
    ],
  ),
  _GuideSection(
    icon: Icons.verified_rounded,
    accentColor: Color(0xFF15803D),
    tag: 'التقييم والتطوير',
    title: 'استعرض تقييماتك واستمع لملاحظة المعلم الصوتية',
    description:
        'اعرف مستواك بالتفصيل في كل تسميع صوتي أو مكالمة حية (Live) عشان تطور تلاوتك باستمرار.',
    bullets: [
      'درجات واضحة للحفظ والتجويد والطلاقة والدقة مع الملاحظات المرتبطة بثواني التسجيل.',
      'استمع للملاحظة الصوتية من معلمك مباشرة داخل صفحة تفاصيل التقييم.',
      'تُحفظ تقييمات المكالمات الحية (Live) أيضاً في سجل تسميعاتك لترجع لها في أي وقت.',
    ],
  ),
  _GuideSection(
    icon: Icons.local_fire_department_rounded,
    accentColor: Color(0xFFEA580C),
    tag: 'المواظبة والترتيب',
    title: 'سلسلة المواظبة (Streak) وترتيب الحلقة',
    description:
        'سمّع يومياً عشان تبني سلسلة مواظبتك وتنافس زمايلك في لوحة شرف الحلقة!',
    bullets: [
      'كل يوم تسمّع فيه (تسجيل صوتي أو مكالمة حية) يزود سلسلتك اليومية.',
      'تابع ترتيبك بين طلاب حلقتك في شاشة ترتيب الحلقة (Leaderboard).',
      'حدّث عدد الأجزاء اللي حفظتها بنفسك في أي وقت من بورتفوليو الإنجازات أو حسابي.',
    ],
  ),
  _GuideSection(
    icon: Icons.military_tech_rounded,
    accentColor: Color(0xFF7C3AED),
    tag: 'الشارات والبورتفوليو',
    title: 'اجمع الشارات وتابع بورتفوليو إنجازاتك',
    description:
        'احتفظ بسجل بطولاتك وشاراتك في مكان واحد يشجعك تكمل رحلة حفظ القرآن.',
    bullets: [
      'افتح شارات المواظبة تلقائياً: ولّع البداية (3 أيام)، ابن الهمة (7)، صنديد (14)، ضرغام (30)، فارس الثبات (60)، وأسطورة الحلقة (100 يوم).',
      'احصل على شارات تكريم خاصة من معلمك (مثل ملك التجويد أو نجم الحلقة) مع رسالته التشجيعية.',
      'افتح بورتفوليو الإنجازات من الشاشة الرئيسية أو صفحة حسابي لمتابعة كل شاراتك.',
    ],
  ),
  _GuideSection(
    icon: Icons.notifications_active_rounded,
    accentColor: Color(0xFF1D4ED8),
    tag: 'الإشعارات الذكية',
    title: 'تذكيرات ذكية تحمي الستريك بتاعك',
    description:
        'إشعارات ودودة بروح سمَّعلي تفكّرك بوردك في المواعيد اللي تختارها بنفسك.',
    bullets: [
      'خصّص موعد تذكير الحفظ وموعد تذكير المراجعة حسب منطقتك الزمنية من حسابي ← إعدادات الإشعارات والتذكيرات.',
      'تنبيه حماية الستريك يوصلك بس لو لسه مسمّعتش النهارده والستريك بتاعك فعلاً في خطر.',
      'تقدر تتحكم في تفعيل أو إيقاف كل نوع إشعار لوحده بكل حرية.',
    ],
  ),
];

/// Comprehensive role-aware User Guide (`دليل الاستخدام`) for both Teachers
/// and Students, revisitable anytime from Settings or Student Profile.
class OnboardingScreen extends StatefulWidget {
  final String nextRoute;

  /// Roles whose quick tutorial the signed-in account may replay from here.
  final Set<TutorialRole> tutorialRoles;

  const OnboardingScreen({
    super.key,
    this.nextRoute = 'dashboard',
    this.tutorialRoles = const {},
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late bool _isStudentTab;

  @override
  void initState() {
    super.initState();
    _isStudentTab = widget.nextRoute == 'studentHome';
  }

  void _finish() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(widget.nextRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections =
        _isStudentTab ? _studentGuideSections : _teacherGuideSections;
    final tutorialRole =
        _isStudentTab ? TutorialRole.student : TutorialRole.teacher;

    return Scaffold(
      backgroundColor: AppColors.appBackground,
      appBar: AppBar(
        title: const Text('دليل استخدام سمَّعلي'),
        actions: [
          TextButton(
            onPressed: _finish,
            child: const Text('إغلاق'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _RoleTabButton(
                        key: const Key('guide_tab_teacher'),
                        label: 'دليل المعلم',
                        icon: Icons.school_rounded,
                        selected: !_isStudentTab,
                        onTap: () => setState(() => _isStudentTab = false),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _RoleTabButton(
                        key: const Key('guide_tab_student'),
                        label: 'دليل الطالب',
                        icon: Icons.auto_stories_rounded,
                        selected: _isStudentTab,
                        onTap: () => setState(() => _isStudentTab = true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                key: ValueKey(_isStudentTab),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                itemCount: sections.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _GuideHeroBanner(isStudent: _isStudentTab),
                        if (widget.tutorialRoles.contains(tutorialRole)) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            key: const Key('guide_replay_tutorial_btn'),
                            onPressed: () => context.push(tutorialRole.path),
                            icon: const Icon(Icons.play_circle_outline_rounded),
                            label: const Text('شاهد الجولة السريعة'),
                          ),
                        ],
                      ],
                    );
                  }
                  return _GuideSectionCard(
                    stepNumber: index,
                    section: sections[index - 1],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.cardBorder)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  key: const Key('guide_finish_btn'),
                  onPressed: _finish,
                  child: const Text('فهمت، ابدأ الآن'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleTabButton extends StatelessWidget {
  const _RoleTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideHeroBanner extends StatelessWidget {
  const _GuideHeroBanner({required this.isStudent});

  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isStudent ? Icons.menu_book_rounded : Icons.workspace_premium_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isStudent
                      ? 'رحلتك مع القرآن في سمَّعلي'
                      : 'كل أدوات إدارة حلقتك في مكان واحد',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isStudent
                      ? 'سجّل تسميعك، اسمع ملاحظات معلمك الصوتية، حافظ على الستريك، واجمع شاراتك!'
                      : 'قيّم التسميعات الصوتية والمكالمات الحية، كرّم طلابك بالشارات، وتابع ترتيب الحلقة.',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideSectionCard extends StatelessWidget {
  const _GuideSectionCard({
    required this.stepNumber,
    required this.section,
  });

  final int stepNumber;
  final _GuideSection section;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: section.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  section.icon,
                  color: section.accentColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: section.accentColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$stepNumber • ${section.tag}',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: section.accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      section.title,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            section.description,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.8,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          for (final bullet in section.bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: section.accentColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      bullet,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.2,
                        height: 1.45,
                        color: AppColors.textPrimary,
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
}
