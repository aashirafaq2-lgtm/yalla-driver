import 'dart:math';

class IraqCityHelper {
  static const Map<String, String> _enToAr = {
    'baghdad': 'بغداد',
    'basra': 'البصرة',
    'mosul': 'الموصل',
    'nineveh': 'نينوى',
    'erbil': 'أربيل',
    'kirkuk': 'كركوك',
    'sulaymaniyah': 'السليمانية',
    'najaf': 'النجف',
    'karbala': 'كربلاء',
    'anbar': 'الأنبار',
    'ramadi': 'الرمادي',
    'fallujah': 'الفلوجة',
    'dohuk': 'دهوك',
    'diyala': 'ديالى',
    'baqubah': 'بعقوبة',
    'babil': 'بابل',
    'hillah': 'الحلة',
    'wasit': 'واسط',
    'kut': 'الكوت',
    'maysan': 'ميسان',
    'amarah': 'العمارة',
    'dhi qar': 'ذي قار',
    'nasiriyah': 'الناصرية',
    'muthanna': 'المثنى',
    'samawah': 'السماوة',
    'qadisiyah': 'القادسية',
    'diwaniyah': 'الديوانية',
    'salahaddin': 'صلاح الدين',
    'tikrit': 'تكريت',
    'selected location': 'الموقع المحدد',
    'choose your location': 'اختر موقعك',
    'pickup location': 'موقع الاستلام',
    'destination': 'الوجهة',
  };

  static const List<Map<String, dynamic>> _governorates = [
    {'en': 'Baghdad', 'lat': 33.3152, 'lng': 44.3661},
    {'en': 'Basra', 'lat': 30.5085, 'lng': 47.7804},
    {'en': 'Mosul', 'lat': 36.3489, 'lng': 43.1577},
    {'en': 'Erbil', 'lat': 36.1911, 'lng': 44.0092},
    {'en': 'Kirkuk', 'lat': 35.4681, 'lng': 44.3922},
    {'en': 'Sulaymaniyah', 'lat': 35.5613, 'lng': 45.4309},
    {'en': 'Najaf', 'lat': 31.9985, 'lng': 44.3398},
    {'en': 'Karbala', 'lat': 32.6160, 'lng': 44.0249},
    {'en': 'Anbar', 'lat': 33.4258, 'lng': 43.2992},
    {'en': 'Dohuk', 'lat': 36.8669, 'lng': 42.9503},
    {'en': 'Diyala', 'lat': 33.7481, 'lng': 44.6056},
    {'en': 'Babil', 'lat': 32.4637, 'lng': 44.4196},
    {'en': 'Wasit', 'lat': 32.5128, 'lng': 45.8182},
    {'en': 'Maysan', 'lat': 31.8356, 'lng': 47.1448},
    {'en': 'Dhi Qar', 'lat': 31.0439, 'lng': 46.2573},
    {'en': 'Muthanna', 'lat': 31.3320, 'lng': 45.2944},
    {'en': 'Qadisiyah', 'lat': 31.9879, 'lng': 44.9255},
    {'en': 'Salahaddin', 'lat': 34.6158, 'lng': 43.6786},
  ];

  /// Detects nearest Iraqi city/governorate from coordinates.
  static String? detectCityFromCoords(double? lat, double? lng) {
    if (lat == null || lng == null || (lat == 0 && lng == 0)) return null;
    String? best;
    double minDist = double.infinity;
    for (final gov in _governorates) {
      final dLat = lat - (gov['lat'] as double);
      final dLng = lng - (gov['lng'] as double);
      final dist = sqrt(dLat * dLat + dLng * dLng);
      if (dist < minDist) {
        minDist = dist;
        best = gov['en'] as String;
      }
    }
    return best;
  }

  /// Translates known location labels & Iraqi city names to Arabic when [isArabic] is true.
  static String localize(String text, bool isArabic) {
    if (!isArabic) return text;
    final key = text.trim().toLowerCase();
    return _enToAr[key] ?? text;
  }

  /// Formats a location label, appending the detected city when it's generic ("Selected Location" / "Choose Your location").
  static String formatLocationWithCity({
    required String rawLabel,
    double? lat,
    double? lng,
    required bool isArabic,
  }) {
    final localizedLabel = localize(rawLabel, isArabic);
    final lower = rawLabel.trim().toLowerCase();
    final isGeneric = lower == 'selected location' ||
        lower == 'choose your location' ||
        lower == 'pickup location' ||
        lower.isEmpty;
    if (!isGeneric) return localizedLabel;

    final city = detectCityFromCoords(lat, lng);
    if (city == null) return localizedLabel;
    final localizedCity = localize(city, isArabic);
    return '$localizedLabel - $localizedCity';
  }
}
