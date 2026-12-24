import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_colors.dart';
import 'app_snackbar.dart';

/// Shared "تواصل مع المطور" card displayed for both Teachers (in `MoreScreen`)
/// and Students (in `StudentProfileScreen`) for bug reports, feature
/// suggestions, and direct contact.
class ContactDeveloperCard extends StatelessWidget {
  const ContactDeveloperCard({super.key});

  static const String developerName = 'عبد الرحمن سعيد';
  static const String whatsappDisplay = '01029711249';
  static const String whatsappInternational = '201029711249';
  static const String emailAddress = 'abdalrahman.saed.tech@gmail.com';

  Future<void> _openWhatsApp(BuildContext context) async {
    final uri = Uri.parse(
      'https://wa.me/$whatsappInternational?text=${Uri.encodeComponent('السلام عليكم، أتواصل بخصوص تطبيق سمَّعلي:')}',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        await Clipboard.setData(const ClipboardData(text: whatsappDisplay));
        if (context.mounted) {
          AppSnackbar.success(
            context,
            'تعذر فتح واتساب؛ تم نسخ الرقم: $whatsappDisplay',
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: whatsappDisplay));
      if (context.mounted) {
        AppSnackbar.success(
          context,
          'تم نسخ رقم الواتساب: $whatsappDisplay',
        );
      }
    }
  }

  Future<void> _openEmail(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: emailAddress,
      queryParameters: const {'subject': 'تطبيق سمَّعلي — ملاحظة / اقتراح'},
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        await Clipboard.setData(const ClipboardData(text: emailAddress));
        if (context.mounted) {
          AppSnackbar.success(
            context,
            'تعذر فتح البريد؛ تم نسخ الإيميل: $emailAddress',
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: emailAddress));
      if (context.mounted) {
        AppSnackbar.success(
          context,
          'تم نسخ البريد الإلكتروني: $emailAddress',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('contact_developer_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.support_agent_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تواصل مع المطور',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'للإبلاغ عن الأعطال أو إرسال الاقتراحات أو التواصل المباشر مع المطور $developerName.',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          _ContactChannelRow(
            key: const Key('contact_dev_whatsapp'),
            icon: Icons.chat_rounded,
            iconColor: const Color(0xFF16A34A),
            iconBg: const Color(0xFFDCFCE7),
            label: 'واتساب',
            value: whatsappDisplay,
            onTap: () => _openWhatsApp(context),
            onCopy: () {
              Clipboard.setData(const ClipboardData(text: whatsappDisplay));
              AppSnackbar.success(context, 'تم نسخ رقم الواتساب');
            },
          ),
          const SizedBox(height: 8),
          _ContactChannelRow(
            key: const Key('contact_dev_email'),
            icon: Icons.email_outlined,
            iconColor: AppColors.primary,
            iconBg: const Color(0xFFE8F3EE),
            label: 'البريد الإلكتروني',
            value: emailAddress,
            onTap: () => _openEmail(context),
            onCopy: () {
              Clipboard.setData(const ClipboardData(text: emailAddress));
              AppSnackbar.success(context, 'تم نسخ البريد الإلكتروني');
            },
          ),
        ],
      ),
    );
  }
}

class _ContactChannelRow extends StatelessWidget {
  const _ContactChannelRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.onTap,
    required this.onCopy,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.appBackground,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'نسخ',
                onPressed: onCopy,
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
