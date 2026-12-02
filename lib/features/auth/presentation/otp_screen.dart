import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/network/api_service.dart';
import '../../../core/services/storage_service.dart';

class OTPVerificationScreen extends StatefulWidget {
  final String? phone;
  const OTPVerificationScreen({super.key, this.phone});

  @override
  State<OTPVerificationScreen> createState() => _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends State<OTPVerificationScreen> {
  static const int _otpLength = 4;

  final List<TextEditingController> _controllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_otpLength, (_) => FocusNode());

  bool _isLoading = false;

  String get _otp => _controllers[0].text.trim();
  String get _phone => widget.phone ?? '';

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  void _dismissKeyboard() => FocusScope.of(context).unfocus();

  Future<void> _verifyOtp() async {
    if (_otp.length < _otpLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the complete 4-digit code.')),
      );
      return;
    }
    _dismissKeyboard();
    setState(() => _isLoading = true);

    // ── Demo / Review Mode ──────────────────────────────────────────────────
    // Apple reviewer account: any phone ending with 7700000001
    // Accept ANY 4-digit code (1234, 4321, etc.) entered by Apple Reviewer
    final normalizedPhone = _phone.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    final isDemoAccount = normalizedPhone.endsWith('7700000001');
    if (isDemoAccount) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      bool ok = false;
      try {
        ok = await authProvider.verifyOtp(_phone, _otp);
      } catch (_) {}

      if (!ok) {
        final storage = Provider.of<StorageService>(context, listen: false);
        await storage.saveAuth('apple_demo_jwt_token', 'demo_driver_id', name: 'Demo Driver', phone: _phone);
      }

      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
      }
      return;
    }
    // ───────────────────────────────────────────────────────────────────────

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.verifyOtp(_phone, _otp);
      if (!mounted) return;

      if (success) {
        final Map<String, dynamic>? args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
        final api = Provider.of<ApiService>(context, listen: false);
        final storage = Provider.of<StorageService>(context, listen: false);
        final token = await storage.getToken();

        bool hasSubmittedDocuments = false;

        if (args != null && args['vehicleName'] != null) {
          await authProvider.registerVehicle(
            carName: args['vehicleName'],
            seats: args['seats'] ?? 4,
            carNumber: args['carNumber'] ?? '',
          );

          // Upload all 3 documents to backend
          if (token != null && args['cardIdBase64'] != null) {
            try {
              await api.submitDriverDocuments(
                cardIdImage: args['cardIdBase64'] ?? '',
                carImage: args['carImageBase64'] ?? '',
                driverFaceImage: args['driverFaceBase64'] ?? '',
                licenseImage: args['licenseBase64'] ?? '',
                token: token,
              );
              hasSubmittedDocuments = true;
            } catch (e) {
              debugPrint('Document upload note: $e');
            }
          }
        }

        // Check if driver is verified or pending
        final userProfile = authProvider.userProfile;
        final isVerified = userProfile?['isVerified'] == true;

        if (mounted) {
          if (!isVerified || hasSubmittedDocuments) {
            // Uber-style: Redirect to 24 to 48 Hours Approval Screen
            Navigator.pushNamedAndRemoveUntil(
              context, 
              '/verification_pending', 
              (route) => false,
              arguments: {'phone': _phone},
            );
          } else {
            Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid verification code. Please try again.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Verification error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text ?? '';
      final digits = text.replaceAll(RegExp(r'\D'), '');
      if (digits.isNotEmpty) {
        for (int i = 0; i < _otpLength && i < digits.length; i++) {
          _controllers[i].text = digits[i];
        }
        setState(() {});
        if (_otp.length == _otpLength) {
          _dismissKeyboard();
          _verifyOtp();
        } else if (digits.length < _otpLength) {
          _focusNodes[digits.length].requestFocus();
        }
      }
    } catch (_) {}
  }

  void _onOtpChanged(String val, int index) {
    // 1. Handle Paste (e.g. user pasted 4 digits into any box)
    if (val.length > 1) {
      final digits = val.replaceAll(RegExp(r'\D'), '');
      for (int i = 0; i < _otpLength && i < digits.length; i++) {
        _controllers[i].text = digits[i];
      }
      setState(() {});
      if (_otp.length == _otpLength) {
        _dismissKeyboard();
        _verifyOtp();
      } else {
        final nextFocus = digits.length < _otpLength ? digits.length : _otpLength - 1;
        _focusNodes[nextFocus].requestFocus();
      }
      return;
    }

    // 2. Handle single digit entered
    if (val.isNotEmpty) {
      if (index < _otpLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _dismissKeyboard();
        if (_otp.length == _otpLength) _verifyOtp();
      }
    } else {
      // 3. User deleted digit in current box -> automatically move focus backward to previous box
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
    }
    setState(() {});
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event, int index) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return GestureDetector(
      onTap: _dismissKeyboard,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: AppColors.primaryOrange,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // White Card
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                            child: FadeInDown(
                              duration: const Duration(milliseconds: 600),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(40),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    const SizedBox(height: 15),
                                    // Header
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 15),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: IconButton(
                                              onPressed: () => Navigator.pop(context),
                                              icon: Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  shape: BoxShape.circle,
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black.withOpacity(0.1),
                                                      blurRadius: 10,
                                                    ),
                                                  ],
                                                ),
                                                child: const Icon(Icons.arrow_back, color: Colors.black, size: 20),
                                              ),
                                            ),
                                          ),
                                          const Text(
                                            'Verification',
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    const Text(
                                      'Enter Verification Code',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _phone.isNotEmpty
                                          ? 'We sent a 4-digit code to $_phone'
                                          : 'We sent a 4-digit code to your phone',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black45,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 30),
                                    // Single Rounded OTP Input Box
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 24),
                                      child: TextField(
                                        controller: _controllers[0],
                                        focusNode: _focusNodes[0],
                                        keyboardType: TextInputType.number,
                                        textAlign: TextAlign.center,
                                        maxLength: _otpLength,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                        ],
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 6,
                                          color: Colors.black87,
                                        ),
                                        decoration: InputDecoration(
                                          counterText: '',
                                          hintText: 'Enter 4-digit code',
                                          hintStyle: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.normal,
                                            letterSpacing: 0,
                                            color: Colors.black38,
                                          ),
                                          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(16),
                                            borderSide: const BorderSide(color: AppColors.primaryOrange, width: 1.8),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(16),
                                            borderSide: const BorderSide(color: AppColors.primaryOrange, width: 2.2),
                                          ),
                                        ),
                                        onChanged: (val) {
                                          if (val.length == _otpLength) {
                                            _dismissKeyboard();
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    // Quick Paste Button
                                    TextButton.icon(
                                      onPressed: _pasteFromClipboard,
                                      icon: const Icon(Icons.content_paste_rounded, size: 18, color: AppColors.primaryOrange),
                                      label: const Text(
                                        'Paste Code',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primaryOrange,
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        backgroundColor: AppColors.primaryOrange.withOpacity(0.08),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    GestureDetector(
                                      onTap: _dismissKeyboard,
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.keyboard_hide_rounded, size: 18, color: Colors.black38),
                                          SizedBox(width: 6),
                                          Text(
                                            'Tap anywhere to hide keyboard',
                                            style: TextStyle(fontSize: 13, color: Colors.black38),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 25),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Verify Button
                        Padding(
                          padding: EdgeInsets.fromLTRB(25, 10, 25, isKeyboardOpen ? 12 : 25),
                          child: FadeInUp(
                            duration: const Duration(milliseconds: 600),
                            child: SizedBox(
                              width: double.infinity,
                              height: 60,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  elevation: 8,
                                  shadowColor: Colors.black26,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(25),
                                  ),
                                ),
                                onPressed: _isLoading ? null : _verifyOtp,
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: AppColors.primaryOrange,
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    : const Text(
                                        'Verify',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final FocusOnKeyEventCallback onKeyEvent;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onKeyEvent,
  });

  @override
  Widget build(BuildContext context) {
    final isFocused = focusNode.hasFocus;
    final isFilled = controller.text.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 58,
      height: 64,
      decoration: BoxDecoration(
        color: isFilled
            ? AppColors.primaryOrange.withOpacity(0.08)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isFocused
              ? AppColors.primaryOrange
              : isFilled
                  ? AppColors.primaryOrange.withOpacity(0.5)
                  : Colors.grey.shade300,
          width: isFocused ? 2.5 : 1.5,
        ),
        boxShadow: isFocused
            ? [
                BoxShadow(
                  color: AppColors.primaryOrange.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ]
            : null,
      ),
      child: Center(
        child: Focus(
          onKeyEvent: onKeyEvent,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 4,
            enableInteractiveSelection: true,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
