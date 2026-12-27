import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/theme/app_colors.dart';
import 'package:quran_mobile/core/theme/app_motion.dart';
import 'package:quran_mobile/features/onboarding/data/tutorial_store.dart';

/// One numbered instruction. When [anchor] is set, the same number is drawn on
/// the page's screenshot at that fraction of its width and height.
class _Step {
  const _Step(this.text, [this.anchor]);

  final String text;
  final Offset? anchor;
}

class _TutorialPage {
  const _TutorialPage({
    required this.title,
    required this.steps,
    this.image,
    this.aspectRatio = 1,
  });

  final String title;
  final List<_Step> steps;

  /// Null for the linking pages, which use [_InviteCodeIllustration].
  final String? image;
  final double aspectRatio;
}

const _studentPages = [
  _TutorialPage(
    title: 'اربط حسابك بمعلّمك',
    steps: [
      _Step('اطلب كود الدعوة من معلّمك واكتبه في «الارتباط بالمعلم».'),
      _Step('اضغط «معاينة» وتأكّد من اسم معلّمك.'),
      _Step('اضغط «إرسال طلب» وانتظر موافقته لتبدأ التسميع.'),
    ],
  ),
  _TutorialPage(
    title: 'سجّل تلاوتك وأرسلها',
    image: 'assets/tutorial/student_record.webp',
    aspectRatio: 765 / 1030,
    steps: [
      _Step('اضغط «تغيير المقطع» واختر ما ستسمّعه.', Offset(0, 0.075)),
      _Step('اضغط الميكروفون وابدأ التسجيل.', Offset(0.25, 0.73)),
      _Step('استمع لتسجيلك، ثم اضغط «مراجعة وإرسال للمعلم».'),
    ],
  ),
  _TutorialPage(
    title: 'افهم تقييمك',
    image: 'assets/tutorial/student_evaluation.webp',
    aspectRatio: 780 / 1000,
    steps: [
      _Step('النتيجة «اجتاز» أو «يُعاد»، مع درجاتك.', Offset(0.03, 0.095)),
      _Step('استمع لملاحظة معلّمك الصوتية إن وُجدت.', Offset(0.97, 0.87)),
      _Step('إن كانت النتيجة «يُعاد»، اضغط «إعادة التسميع».'),
    ],
  ),
  _TutorialPage(
    title: 'داوم ولو آية',
    image: 'assets/tutorial/student_progress.webp',
    aspectRatio: 780 / 896,
    steps: [
      _Step('سمّع كل يوم لتزيد سلسلة مواظبتك.', Offset(0, 0.095)),
      _Step('تابع ترتيبك في الحلقة.', Offset(1, 0.095)),
      _Step('اجمع الشارات من المواظبة ومن معلّمك.', Offset(1, 0.72)),
    ],
  ),
];

const _teacherPages = [
  _TutorialPage(
    title: 'ادعُ طلابك',
    steps: [
      _Step('من تبويب «الطلاب» اضغط «توليد كود دعوة».'),
      _Step('اضغط «مشاركة الكود» وأرسله إلى طلابك.'),
      _Step('عند وصول طلب الانضمام اضغط «قبول».'),
    ],
  ),
  _TutorialPage(
    title: 'استقبل التسميعات وقيّمها',
    image: 'assets/tutorial/teacher_inbox.webp',
    aspectRatio: 780 / 750,
    steps: [
      _Step('افتح «التسميعات» لترى ما ينتظر تقييمك.', Offset(1, 0.075)),
      _Step('اضغط «ابدأ التقييم»، واستمع وأضف ملاحظاتك.', Offset(0, 0.54)),
      _Step('اختر «اجتاز» أو «يُعاد»، ثم اضغط «نشر التقييم».'),
    ],
  ),
  _TutorialPage(
    title: 'المهام والتقييم اللايف',
    image: 'assets/tutorial/teacher_dashboard.webp',
    aspectRatio: 780 / 668,
    steps: [
      _Step('«تقييم لايف»: وثّق تسميعاً تمّ في مكالمة.', Offset(0, 0.25)),
      _Step('«المهام»: حدّد لطالبك المقطع المطلوب.', Offset(0, 0.49)),
    ],
  ),
  _TutorialPage(
    title: 'تابع حلقتك وحفّز طلابك',
    image: 'assets/tutorial/teacher_leaderboard.webp',
    aspectRatio: 780 / 442,
    steps: [
      _Step('«لوحة الترتيب»: أكثر طلابك مواظبة.', Offset(1, 0.2)),
      _Step('«التقارير»: أرقام الحلقة وتقرير كل طالب.'),
      _Step('«منح شارة»: كافئ طالبك من تبويب «الطلاب».'),
    ],
  ),
];

/// First-launch tutorial: the few steps each role needs, one per page. The
/// router shows it once before the role's home; the user guide can replay it.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, required this.role, required this.userId});

  final TutorialRole role;
  final String userId;

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _controller = PageController();
  int _index = 0;

  List<_TutorialPage> get _pages =>
      widget.role == TutorialRole.student ? _studentPages : _teacherPages;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() {
    TutorialStore.markSeen(widget.role, widget.userId);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.role.homePath);
    }
  }

  void _next() {
    if (_index == _pages.length - 1) {
      _finish();
    } else if (context.reduceMotion) {
      _controller.jumpToPage(_index + 1);
    } else {
      _controller.nextPage(duration: AppMotion.base, curve: AppMotion.move);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _pages.length - 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        backgroundColor: AppColors.appBackground,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  // Keeps its space on the last page so the content is stable.
                  child: Visibility.maintain(
                    visible: !isLast,
                    child: TextButton(
                      key: const Key('tutorial_skip_btn'),
                      onPressed: _finish,
                      child: const Text('تخطي'),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) =>
                      _PageContent(page: _pages[i], role: widget.role),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: Column(
                  children: [
                    _PageDots(count: _pages.length, index: _index),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        key: const Key('tutorial_next_btn'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: _next,
                        child: Text(isLast ? 'ابدأ الآن' : 'التالي'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'الصفحة ${index + 1} من $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: context.motionDuration(AppMotion.fast),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i == index ? AppColors.primary : AppColors.cardBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
        ],
      ),
    );
  }
}

class _PageContent extends StatelessWidget {
  const _PageContent({required this.page, required this.role});

  final _TutorialPage page;
  final TutorialRole role;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: (constraints.maxHeight * 0.54)
                        .clamp(180.0, 460.0)
                        .toDouble(),
                  ),
                  child: page.image == null
                      ? _InviteCodeIllustration(role: role)
                      : _AnnotatedScreenshot(page: page),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  page.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Reem Kufi',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < page.steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _NumberBadge(i + 1),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          page.steps[i].text,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14,
                            height: 1.6,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge(this.number);

  static const double size = 26;

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.accentText,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        '$number',
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _AnnotatedScreenshot extends StatelessWidget {
  const _AnnotatedScreenshot({required this.page});

  final _TutorialPage page;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: page.aspectRatio,
      child: Stack(
        children: [
          // Half a badge of margin, so a badge can sit on the image's edge.
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(_NumberBadge.size / 2),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.primaryDark, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.asset(
                    page.image!,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          ),
          for (var i = 0; i < page.steps.length; i++)
            if (page.steps[i].anchor case final anchor?)
              Align(
                // Physical left/right: screenshots are not mirrored in RTL.
                alignment: FractionalOffset(anchor.dx, anchor.dy),
                child: _NumberBadge(i + 1),
              ),
        ],
      ),
    );
  }
}

/// Sketch of the invite-code card, with the same labels as the real screens.
class _InviteCodeIllustration extends StatelessWidget {
  const _InviteCodeIllustration({required this.role});

  final TutorialRole role;

  @override
  Widget build(BuildContext context) {
    final isStudent = role == TutorialRole.student;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: MediaQuery.withNoTextScaling(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primarySoft,
                child: Icon(
                  isStudent ? Icons.school_outlined : Icons.group_add_outlined,
                  size: 28,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isStudent ? 'الارتباط بالمعلم' : 'كود دعوة الحلقة',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accentBorder),
                ),
                child: const Text(
                  'AB12CD34',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 22,
                    letterSpacing: 5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (isStudent) ...[
                    const Expanded(child: _FakeButton('معاينة')),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: _FakeButton('إرسال طلب', filled: true),
                    ),
                  ] else
                    const Expanded(
                      child: _FakeButton('مشاركة الكود', filled: true),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FakeButton extends StatelessWidget {
  const _FakeButton(this.label, {this.filled = false});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: filled ? AppColors.onPrimary : AppColors.primary,
        ),
      ),
    );
  }
}
