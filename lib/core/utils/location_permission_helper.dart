import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// Ensures location permission is granted only after showing a Google Play
/// compliant Prominent Disclosure dialog with explicit Agree / Decline actions.
class LocationPermissionHelper {
  /// Checks current location permission. If [LocationPermission.denied], shows
  /// a prominent disclosure dialog first. Only requests Android/iOS location
  /// permission if the user explicitly taps Agree.
  static Future<LocationPermission> requestWithDisclosure(
    BuildContext context,
  ) async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always ||
        permission == LocationPermission.deniedForever) {
      return permission;
    }

    if (!context.mounted) return LocationPermission.denied;

    final bool? agreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final isArabic = Localizations.localeOf(ctx).languageCode == 'ar';
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6B00).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: Color(0xFFFF6B00),
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isArabic ? 'استخدام بيانات الموقع' : 'Location Data Disclosure',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic
                      ? 'يجمع تطبيق Yalla Driver بيانات موقعك الجغرافي ويستخدمها (بما في ذلك في الخلفية أثناء الاتصال أو أثناء الرحلة) للأغراض التالية:'
                      : 'Yalla Driver collects and uses your location data (including in the background while online or during an active trip) to enable:',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                _buildBullet(
                  Icons.local_taxi_rounded,
                  isArabic
                      ? 'مطابقة طلبات الرحلات والتوصيل القريبة منك.'
                      : 'Nearby ride and parcel delivery matching.',
                ),
                const SizedBox(height: 10),
                _buildBullet(
                  Icons.navigation_rounded,
                  isArabic
                      ? 'الملاحة وتوجيهك إلى نقاط الاستلام والتوصيل.'
                      : 'Turn-by-turn navigation to pickup and drop-off points.',
                ),
                const SizedBox(height: 10),
                _buildBullet(
                  Icons.route_rounded,
                  isArabic
                      ? 'تتبع الرحلة المباشر ومشاركته مع الراكب.'
                      : 'Live trip tracking for passenger updates and safety.',
                ),
                const SizedBox(height: 14),
                Text(
                  isArabic
                      ? 'بالضغط على "موافق"، فإنك توافق على جمع واستخدام بيانات موقعك لهذه الأغراض.'
                      : 'By tapping "Agree", you consent to the collection and use of your location data for these purposes.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(
                      isArabic ? 'رفض' : 'Decline',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B00),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(
                      isArabic ? 'موافق' : 'Agree',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (agreed != true) {
      return LocationPermission.denied;
    }

    return await Geolocator.requestPermission();
  }

  static Widget _buildBullet(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFFFF6B00)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13.5, height: 1.35),
          ),
        ),
      ],
    );
  }
}
