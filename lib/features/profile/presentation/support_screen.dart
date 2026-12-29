import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/driver_locale_provider.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  static const String _supportPhoneDisplay = '07745892969';
  static const String _supportPhoneIntl = '+9647745892969';
  static const String _supportWhatsappDigits = '9647745892969';
  static const String _supportEmail = 'support@yalla.app';

  Future<void> _openWhatsApp(BuildContext context, bool isArabic) async {
    final msg = isArabic
        ? 'مرحباً، أنا سائق في تطبيق يلا وأحتاج إلى مساعدة.'
        : 'Hello, I am a Yalla Driver and need assistance.';
    final waWebUri = Uri.parse(
      'https://wa.me/$_supportWhatsappDigits?text=${Uri.encodeComponent(msg)}',
    );
    final waAppUri = Uri.parse(
      'whatsapp://send?phone=$_supportWhatsappDigits&text=${Uri.encodeComponent(msg)}',
    );

    try {
      if (await canLaunchUrl(waAppUri)) {
        await launchUrl(waAppUri, mode: LaunchMode.externalApplication);
        return;
      }
      if (await launchUrl(waWebUri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {}

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر فتح واتساب. الرقم: $_supportPhoneDisplay'
                : 'Could not open WhatsApp. Number: $_supportPhoneDisplay',
          ),
        ),
      );
    }
  }

  Future<void> _callSupport(BuildContext context, bool isArabic) async {
    final telUri = Uri(scheme: 'tel', path: _supportPhoneIntl);
    try {
      if (await launchUrl(telUri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {}

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'رقم الدعم: $_supportPhoneDisplay'
                : 'Support number: $_supportPhoneDisplay',
          ),
        ),
      );
    }
  }

  Future<void> _emailSupport(BuildContext context, bool isArabic) async {
    final mailUri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: {
        'subject': isArabic ? 'دعم السائقين - تطبيق يلا' : 'Yalla Driver Support',
      },
    );
    try {
      if (await launchUrl(mailUri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {}

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'البريد الإلكتروني للدعم: $_supportEmail'
                : 'Support email: $_supportEmail',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Provider.of<DriverLocaleProvider>(context);
    final isArabic = locale.isArabic;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isArabic ? 'مركز الدعم' : 'Support',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: isArabic ? 'NotoKufiArabic' : null,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            isArabic ? Icons.chevron_right : Icons.chevron_left,
            color: AppColors.primaryOrange,
            size: 32,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const Icon(Icons.support_agent, size: 96, color: AppColors.primaryOrange),
              const SizedBox(height: 18),
              Text(
                isArabic ? 'كيف يمكننا مساعدتك؟' : 'How can we help you?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  fontFamily: isArabic ? 'NotoKufiArabic' : null,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isArabic
                    ? 'فريقنا متاح على مدار الساعة لمساعدتك عبر واتساب أو الاتصال المباشر.'
                    : 'Our team is available 24/7 to assist you via WhatsApp or direct call.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                  fontFamily: isArabic ? 'NotoKufiArabic' : null,
                ),
              ),
              const SizedBox(height: 32),

              // Primary WhatsApp Support
              _buildSupportOption(
                context,
                Icons.chat_rounded,
                isArabic ? 'تواصل عبر واتساب' : 'WhatsApp Support',
                isArabic
                    ? '$_supportPhoneDisplay · رد فوري 24/7'
                    : '$_supportPhoneDisplay · Instant 24/7 Support',
                iconColor: const Color(0xFF25D366),
                borderColor: const Color(0xFF25D366).withOpacity(0.45),
                isArabic: isArabic,
                onTap: () => _openWhatsApp(context, isArabic),
              ),
              const SizedBox(height: 15),

              // Direct Call Support
              _buildSupportOption(
                context,
                Icons.phone_outlined,
                isArabic ? 'مركز الاتصال' : 'Call Support',
                '+964 774 589 2969',
                iconColor: AppColors.primaryOrange,
                borderColor: Colors.black.withOpacity(0.08),
                isArabic: isArabic,
                onTap: () => _callSupport(context, isArabic),
              ),
              const SizedBox(height: 15),

              // Email Support
              _buildSupportOption(
                context,
                Icons.email_outlined,
                isArabic ? 'دعم البريد الإلكتروني' : 'Email Support',
                _supportEmail,
                iconColor: AppColors.primaryOrange,
                borderColor: Colors.black.withOpacity(0.08),
                isArabic: isArabic,
                onTap: () => _emailSupport(context, isArabic),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSupportOption(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle, {
    required Color iconColor,
    required Color borderColor,
    required bool isArabic,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: isArabic ? 'NotoKufiArabic' : null,
          ),
        ),
        subtitle: Text(
          subtitle,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontFamily: isArabic ? 'NotoKufiArabic' : null),
        ),
        trailing: Icon(isArabic ? Icons.chevron_left : Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
