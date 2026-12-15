import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animate_do/animate_do.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/auth_screen_layout.dart';
import '../../../core/widgets/iq_widgets.dart';
import '../../../core/network/api_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/providers/driver_locale_provider.dart';

import 'dart:io';
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

class SignUpVehicleScreen extends StatefulWidget {
  const SignUpVehicleScreen({super.key});

  @override
  State<SignUpVehicleScreen> createState() => _SignUpVehicleScreenState();
}

class _SignUpVehicleScreenState extends State<SignUpVehicleScreen> {
  final TextEditingController _vehicleNameController = TextEditingController(text: 'Toyota Camry');
  final TextEditingController _carNumberController = TextEditingController(text: 'IQ-1234');

  int seats = 4;
  bool _isCardIdUploaded = false;
  bool _isCarImageUploaded = false;
  bool _isDriverFaceUploaded = false;
  bool _isLoading = false;
  
  Uint8List? _cardIdBytes;
  Uint8List? _carImageBytes;
  Uint8List? _driverFaceBytes;

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _vehicleNameController.dispose();
    _carNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickFile(int uploadType, Function(void Function()) setDialogState) async {
    // 0: Card ID, 1: Car Image, 2: Driver Face
    try {
      Uint8List? bytes;
      try {
        final XFile? photo = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
        if (photo != null) {
          bytes = await photo.readAsBytes();
        }
      } catch (e) {
        debugPrint('ImagePicker error in vehicle screen: $e');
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
          if (uploadType == 0) {
            _cardIdBytes = capturedBytes;
          } else if (uploadType == 1) {
            _carImageBytes = capturedBytes;
          } else {
            _driverFaceBytes = capturedBytes;
          }
        });
        setState(() {
          if (uploadType == 0) {
            _cardIdBytes = capturedBytes;
          } else if (uploadType == 1) {
            _carImageBytes = capturedBytes;
          } else {
            _driverFaceBytes = capturedBytes;
          }
        });
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
      if (mounted) {
        final locale = Provider.of<DriverLocaleProvider>(context, listen: false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${locale.tr("error")}: ${e.toString()}')),
        );
      }
    }
  }

  void _showUploadDialog(String title, int uploadType) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Uint8List? currentBytes;
          if (uploadType == 0) {
            currentBytes = _cardIdBytes;
          } else if (uploadType == 1) {
            currentBytes = _carImageBytes;
          } else {
            currentBytes = _driverFaceBytes;
          }
          
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Center(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _pickFile(uploadType, setDialogState),
                  child: Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: currentBytes != null ? const Color(0xFF65CA28) : AppColors.primaryOrange.withOpacity(0.2), 
                        width: 2
                      ),
                    ),
                    child: currentBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.memory(currentBytes, fit: BoxFit.cover),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt_outlined, size: 50, color: AppColors.primaryOrange.withOpacity(0.6)),
                              const SizedBox(height: 10),
                              const Text('Click to Choose Picture', style: TextStyle(color: Colors.black45, fontSize: 13, fontWeight: FontWeight.bold)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: currentBytes == null ? null : () {
                      setState(() {
                        if (uploadType == 0) {
                          _isCardIdUploaded = true;
                        } else if (uploadType == 1) {
                          _isCarImageUploaded = true;
                        } else {
                          _isDriverFaceUploaded = true;
                        }
                      });
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('$title uploaded successfully!')),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      disabledBackgroundColor: Colors.grey.shade300,
                    ),
                    child: const Text('Submit Document', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleNext(String? phone, String? fullName, [Map<String, dynamic>? args]) async {
    final locale = Provider.of<DriverLocaleProvider>(context, listen: false);
    if (_vehicleNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_enter_car_name'))));
      return;
    }
    if (_carNumberController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_enter_car_number'))));
      return;
    }
    if (!_isCardIdUploaded) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_upload_card_id'))));
      return;
    }
    if (!_isCarImageUploaded) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_upload_car_image'))));
      return;
    }
    if (!_isDriverFaceUploaded) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(locale.tr('val_upload_driver_face'))));
      return;
    }

    String rawPhone = (phone ?? '07701234567').trim().replaceAll(RegExp(r'\D'), '');
    if (rawPhone.startsWith('964')) rawPhone = rawPhone.substring(3);
    if (rawPhone.startsWith('0')) rawPhone = rawPhone.substring(1);
    final cleanPhone = '+964$rawPhone';

    setState(() => _isLoading = true);
    try {
      final api = Provider.of<ApiService>(context, listen: false);
      final storage = Provider.of<StorageService>(context, listen: false);

      await storage.saveVehicleInfo(
        _vehicleNameController.text.trim(),
        _carNumberController.text.trim(),
      );

      final cardIdBase64 = _cardIdBytes != null ? base64Encode(_cardIdBytes!) : '';
      final carImageBase64 = _carImageBytes != null ? base64Encode(_carImageBytes!) : '';
      final driverFaceBase64 = _driverFaceBytes != null ? base64Encode(_driverFaceBytes!) : '';

      // CRITICAL FIX: Call registerDriverAccount to generate & send OTP via WhatsApp/SMS
      // Previously this was missing, causing "No OTP record found" on verification
      final registerResponse = await api.registerDriverAccount(
        cleanPhone,
        fullName ?? '',
        age: null,
      );

      if (registerResponse.statusCode != 200 && registerResponse.statusCode != 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to create account. Please try again.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }

      if (mounted) {
        Navigator.pushNamed(
          context, 
          '/otp',
          arguments: {
            'phone': cleanPhone,
            'fullName': fullName ?? '',
            'vehicleName': _vehicleNameController.text.trim(),
            'carNumber': _carNumberController.text.trim(),
            'seats': seats,
            'cardIdBase64': cardIdBase64,
            'carImageBase64': carImageBase64,
            'driverFaceBase64': driverFaceBase64,
            'licenseBase64': args?['licenseBase64'] ?? '',
          },
        );
      }
    } catch (e) {
      debugPrint('Register Driver Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending OTP: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Provider.of<DriverLocaleProvider>(context);
    final Map<String, dynamic>? args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final String? phone = args?['phone'];
    final String? fullName = args?['fullName'];

    return AuthScreenLayout(
      title: locale.tr('sign_up_title'),
      onBack: () => Navigator.pop(context),
      bottomButton: IQButton(
        label: _isLoading ? locale.tr('initializing') : locale.tr('next'),
        onTap: () => _handleNext(phone, fullName, args),
      ),
      child: Column(
        children: [
          IQTextField(
            hintText: locale.tr('car_name_hint'),
            controller: _vehicleNameController,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\u0600-\u06FFa-zA-Z0-9\s]')),
            ],
          ),
          
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 20),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  locale.tr('number_of_seats'),
                  style: TextStyle(color: Colors.grey.withOpacity(0.6), fontSize: 13),
                ),
                Row(
                  children: [
                    _buildCounterBtn(Icons.remove, () {
                      if (seats > 1) setState(() => seats--);
                    }),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$seats',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                      ),
                    ),
                    _buildCounterBtn(Icons.add, () {
                      setState(() => seats++);
                    }),
                  ],
                ),
              ],
            ),
          ),

          IQTextField(
            hintText: locale.tr('car_number_hint'),
            controller: _carNumberController,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\u0600-\u06FFa-zA-Z0-9\-\s]')),
            ],
          ),

          _buildFunctionalUploadBox(
            label: locale.tr('upload_card_id'),
            isUploaded: _isCardIdUploaded,
            onTap: () => _showUploadDialog(locale.tr('upload_card_id'), 0),
          ),

          _buildFunctionalUploadBox(
            label: locale.tr('upload_car_image'),
            isUploaded: _isCarImageUploaded,
            onTap: () => _showUploadDialog(locale.tr('upload_car_image'), 1),
          ),

          _buildFunctionalUploadBox(
            label: locale.tr('driver_face_photo'),
            isUploaded: _isDriverFaceUploaded,
            onTap: () => _showUploadDialog(locale.tr('driver_face_photo'), 2),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black12),
        ),
        child: Icon(icon, size: 18, color: Colors.black87),
      ),
    );
  }

  Widget _buildFunctionalUploadBox({required String label, required bool isUploaded, required VoidCallback onTap}) {
    return FadeInUp(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          margin: const EdgeInsets.only(bottom: 15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isUploaded ? const Color(0xFF65CA28) : Colors.black.withOpacity(0.08),
              width: isUploaded ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isUploaded ? '$label uploaded' : label,
                style: TextStyle(
                  color: isUploaded ? const Color(0xFF65CA28) : Colors.black54,
                  fontWeight: isUploaded ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (isUploaded) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle, color: Color(0xFF65CA28), size: 20),
              ]
            ],
          ),
        ),
      ),
    );
  }
}

