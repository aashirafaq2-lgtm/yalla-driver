import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/driver_locale_provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'dart:io';
import 'dart:convert';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/auth_screen_layout.dart';
import '../../../core/widgets/iq_widgets.dart';

class SignUpPersonalScreen extends StatefulWidget {
  const SignUpPersonalScreen({super.key});

  @override
  State<SignUpPersonalScreen> createState() => _SignUpPersonalScreenState();
}

class _SignUpPersonalScreenState extends State<SignUpPersonalScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  
  DateTime? _selectedDOB;
  int? _calculatedAge;
  String? _selectedFrom;
  String? _selectedTo;
  bool _isDriverLicenseUploaded = false;
  Uint8List? _licenseImageBytes;

  final ImagePicker _picker = ImagePicker();

  final List<String> _cities = [
    'Baghdad',
    'Kirkuk',
    'Erbil',
    'Basra',
    'Sulaymaniyah',
    'Mosul',
    'Najaf',
    'Karbala',
    'Duhok',
    'Anbar',
    'Babylon',
    'Diyala',
    'Wasit',
    'Saladin',
    'Maysan',
    'Dhi Qar',
    'Muthanna',
    'Qadisiyyah',
  ];

  static const Map<String, String> _cityArabicMap = {
    'Baghdad': 'بغداد',
    'Kirkuk': 'كركوك',
    'Erbil': 'أربيل',
    'Basra': 'البصرة',
    'Sulaymaniyah': 'السليمانية',
    'Mosul': 'الموصل (نينوى)',
    'Najaf': 'النجف',
    'Karbala': 'كربلاء',
    'Duhok': 'دهوك',
    'Anbar': 'الأنبار',
    'Babylon': 'بابل',
    'Diyala': 'ديالى',
    'Wasit': 'واسط',
    'Saladin': 'صلاح الدين',
    'Maysan': 'ميسان',
    'Dhi Qar': 'ذي قار',
    'Muthanna': 'المثنى',
    'Qadisiyyah': 'القادسية',
  };

  String _getCityName(String city, bool isArabic) => isArabic ? (_cityArabicMap[city] ?? city) : city;

  void _showCityPicker(bool isFrom) {
    final locale = Provider.of<DriverLocaleProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.65,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Text(locale.tr('select_governorate'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                Expanded(
                  child: ListView.separated(
                    itemCount: _cities.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: Colors.black.withOpacity(0.06)),
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Center(
                          child: Text(
                            _getCityName(_cities[index], locale.isArabic),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontFamily: locale.isArabic ? 'NotoKufiArabic' : null,
                            ),
                          ),
                        ),
                        onTap: () {
                          setState(() {
                            if (isFrom) {
                              _selectedFrom = _cities[index];
                            } else {
                              _selectedTo = _cities[index];
                            }
                          });
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectDateOfBirth() async {
    final DateTime now = DateTime.now();
    final DateTime initialDate = DateTime(now.year - 20, now.month, now.day);
    final DateTime firstDate = DateTime(1940);
    final DateTime lastDate = DateTime(now.year - 16, now.month, now.day);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDOB ?? initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'SELECT YOUR DATE OF BIRTH',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryOrange,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final today = DateTime.now();
      int age = today.year - picked.year;
      if (today.month < picked.month || (today.month == picked.month && today.day < picked.day)) {
        age--;
      }
      setState(() {
        _selectedDOB = picked;
        _calculatedAge = age;
      });
    }
  }

  Future<void> _pickFile(Function(void Function()) setDialogState) async {
    try {
      Uint8List? bytes;
      try {
        final XFile? photo = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
        if (photo != null) {
          bytes = await photo.readAsBytes();
        }
      } catch (e) {
        debugPrint('ImagePicker error, falling back to FilePicker: $e');
      }

      if (bytes == null) {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.image,
          allowMultiple: false,
          withData: true,
        );
        if (result != null && result.files.isNotEmpty) {
          if (result.files.single.bytes != null) {
            bytes = result.files.single.bytes;
          } else if (result.files.single.path != null) {
            bytes = await File(result.files.single.path!).readAsBytes();
          }
        }
      }

      if (bytes != null) {
        final capturedBytes = bytes;
        setDialogState(() {
          _licenseImageBytes = capturedBytes;
        });
        setState(() {
          _licenseImageBytes = capturedBytes;
        });
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: ${e.toString()}')),
        );
      }
    }
  }

  void _showUploadDialog(String title) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final locale = Provider.of<DriverLocaleProvider>(context, listen: false);
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Center(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _pickFile(setDialogState),
                  child: Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: _licenseImageBytes != null ? const Color(0xFF65CA28) : AppColors.primaryOrange.withOpacity(0.2), 
                        width: 2
                      ),
                    ),
                    child: _licenseImageBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.memory(_licenseImageBytes!, fit: BoxFit.cover),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined, size: 50, color: AppColors.primaryOrange.withOpacity(0.6)),
                              const SizedBox(height: 10),
                              Text(locale.tr('click_choose_picture'), style: const TextStyle(color: Colors.black45, fontSize: 13, fontWeight: FontWeight.bold)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _licenseImageBytes == null ? null : () {
                      setState(() => _isDriverLicenseUploaded = true);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(locale.tr('doc_saved'))),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      disabledBackgroundColor: Colors.grey.shade300,
                    ),
                    child: Text(locale.tr('submit_document'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = Provider.of<DriverLocaleProvider>(context);
    return AuthScreenLayout(
      title: locale.tr('sign_up_title'),
      onBack: () => Navigator.pop(context),
      bottomButton: IQButton(
        label: locale.tr('next'),
        onTap: () {
          if (_nameController.text.trim().isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_enter_name'))));
            return;
          }
          // DOB is optional — not required per App Store guidelines
          if (_phoneController.text.trim().isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_enter_phone_num'))));
            return;
          }
          if (_selectedFrom == null || _selectedTo == null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_select_work_area'))));
            return;
          }
          if (!_isDriverLicenseUploaded) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_upload_license'))));
            return;
          }
          String rawPhone = _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');
          if (rawPhone.startsWith('964')) rawPhone = rawPhone.substring(3);
          if (rawPhone.startsWith('0')) rawPhone = rawPhone.substring(1);
          final formattedPhone = '+964$rawPhone';

          Navigator.pushNamed(
            context, 
            '/signup_vehicle',
            arguments: {
              'phone': formattedPhone,
              'fullName': _nameController.text.trim(),
              'email': _emailController.text.trim(),
              'dob': _selectedDOB?.toIso8601String(),
              'age': _calculatedAge,
              'licenseBase64': _licenseImageBytes != null ? base64Encode(_licenseImageBytes!) : '',
            },
          );
        },
      ),
      child: Column(
        children: [
          IQTextField(
            hintText: locale.tr('full_name'),
            controller: _nameController,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r"[\u0600-\u06FFa-zA-Z\s]"))
            ],
          ),

          IQPhoneInput(controller: _phoneController),
          const SizedBox(height: 18),

          IQTextField(
            hintText: locale.tr('email_optional'), 
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 18),
          
          Container(
            height: 60,
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.black.withOpacity(0.08)),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Center(
                    child: Text(
                      locale.tr('work_area'),
                      style: TextStyle(color: Colors.grey.withOpacity(0.6), fontSize: 13),
                    ),
                  ),
                ),
                Container(width: 1, height: 30, color: Colors.black.withOpacity(0.05)),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: () => _showCityPicker(true),
                    child: Center(
                      child: Text(
                        (_selectedFrom != null ? _getCityName(_selectedFrom!, locale.isArabic) : locale.tr('from')),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _selectedFrom == null ? Colors.black26 : Colors.black,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 30, color: Colors.black.withOpacity(0.05)),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: () => _showCityPicker(false),
                    child: Center(
                      child: Text(
                        (_selectedTo != null ? _getCityName(_selectedTo!, locale.isArabic) : locale.tr('to')),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _selectedTo == null ? Colors.black26 : Colors.black,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          FadeInUp(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showUploadDialog(locale.tr('upload_license_title')),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: _isDriverLicenseUploaded ? const Color(0xFF65CA28) : Colors.black.withOpacity(0.08),
                    width: _isDriverLicenseUploaded ? 1.5 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isDriverLicenseUploaded ? locale.tr('license_uploaded') : locale.tr('upload_license'),
                      style: TextStyle(
                        color: _isDriverLicenseUploaded ? const Color(0xFF65CA28) : Colors.black54,
                        fontWeight: _isDriverLicenseUploaded ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    if (_isDriverLicenseUploaded) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.check_circle, color: Color(0xFF65CA28), size: 20),
                    ]
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
