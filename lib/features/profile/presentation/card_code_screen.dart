import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/driver_locale_provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/network/api_service.dart';
import '../../../../core/services/storage_service.dart';

class CardCodeScreen extends StatefulWidget {
  const CardCodeScreen({super.key});

  @override
  State<CardCodeScreen> createState() => _CardCodeScreenState();
}

class _CardCodeScreenState extends State<CardCodeScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _redeemCard() async {
    final locale = Provider.of<DriverLocaleProvider>(context, listen: false);
    final isArabic = locale.isArabic;
    final code = _codeController.text.trim().toUpperCase();

    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isArabic ? 'يرجى إدخال رمز البطاقة' : 'Please enter the card code'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final api = Provider.of<ApiService>(context, listen: false);
      final storage = Provider.of<StorageService>(context, listen: false);
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final token = await storage.getToken();

      if (token == null || token.isEmpty) {
        throw Exception(isArabic ? 'يرجى تسجيل الدخول مجدداً' : 'Please sign in again');
      }

      final res = await api.topUpWallet(code, token);
      final num? addedAmount = res.data?['amount'] as num?;
      await auth.loadProfile();

      if (mounted) {
        Navigator.pushReplacementNamed(
          context,
          '/card_success',
          arguments: {'amount': addedAmount?.toDouble()},
        );
      }
    } on DioException catch (e) {
      final msg = e.response?.data?['error']?.toString() ??
          (isArabic ? 'رمز البطاقة غير صالح أو مستخدم مسبقاً' : 'Invalid or already used card code');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isArabic ? 'تعذر شحن البطاقة، حاول مجدداً' : 'Could not redeem card: $e'),
            backgroundColor: Colors.red,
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
    final isArabic = locale.isArabic;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            isArabic ? Icons.chevron_right : Icons.chevron_left,
            color: AppColors.primaryOrange,
            size: 32,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          isArabic ? 'بطاقة يَلَّا' : 'Yalla Card',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
            fontFamily: isArabic ? 'NotoKufiArabic' : null,
          ),
        ),
      ),
      body: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 30),
              FadeInDown(
                child: Text(
                  isArabic ? 'أدخل رمز بطاقة يَلَّا' : 'Enter the Yalla Card code',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontFamily: isArabic ? 'NotoKufiArabic' : null,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Code Input
              FadeInUp(
                delay: const Duration(milliseconds: 100),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: TextField(
                    controller: _codeController,
                    textDirection: TextDirection.ltr,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      border: InputBorder.none,
                      hintText: isArabic ? 'رمز بطاقة يَلَّا' : 'Yalla Card code',
                      hintStyle: TextStyle(
                        color: Colors.black26,
                        fontSize: 14,
                        fontFamily: isArabic ? 'NotoKufiArabic' : null,
                      ),
                    ),
                  ),
                ),
              ),

              const Spacer(),

              // Apply Button
              FadeInUp(
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _redeemCard,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                          )
                        : Text(
                            isArabic ? 'تطبيق' : 'Apply',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              fontFamily: isArabic ? 'NotoKufiArabic' : null,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
