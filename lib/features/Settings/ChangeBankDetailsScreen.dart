import 'dart:convert';
import 'dart:io';
import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ChangeBankDetailsScreen extends StatefulWidget {
  const ChangeBankDetailsScreen({super.key});

  @override
  State<ChangeBankDetailsScreen> createState() =>
      _ChangeBankDetailsScreenState();
}

class _ChangeBankDetailsScreenState extends State<ChangeBankDetailsScreen> {
  final _accountNoCtrl       = TextEditingController();
  final _reAccountNoCtrl     = TextEditingController();
  final _bankNameCtrl        = TextEditingController();
  final _accountHolderCtrl   = TextEditingController();
  final _ifscCtrl            = TextEditingController();

  File? _proofFile;
  bool  _isLoading = false;

  final _storage = const FlutterSecureStorage();
  final _picker  = ImagePicker();

  static const String _baseUrl = 'https://admin.astrogurujii.com/';

  @override
  void dispose() {
    _accountNoCtrl.dispose();
    _reAccountNoCtrl.dispose();
    _bankNameCtrl.dispose();
    _accountHolderCtrl.dispose();
    _ifscCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final c = context.colors;
    showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              _pickerTile(
                icon: Icons.camera_alt_rounded,
                label: 'Take Photo',
                colors: const [AppTheme.divinPurple, Color(0xFF5B2569)],
                c: c,
                onTap: () async {
                  Navigator.pop(context);
                  final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
                  if (picked != null) setState(() => _proofFile = File(picked.path));
                },
              ),
              _pickerTile(
                icon: Icons.photo_library_rounded,
                label: 'Choose from Gallery',
                colors: const [AppTheme.divinGolden, AppTheme.divinOrange],
                c: c,
                onTap: () async {
                  Navigator.pop(context);
                  final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                  if (picked != null) setState(() => _proofFile = File(picked.path));
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pickerTile({
    required IconData icon,
    required String label,
    required List<Color> colors,
    required AppColors c,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: colors)),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
      title: Text(label, style: TextStyle(color: c.text, fontWeight: FontWeight.w600, fontSize: 14)),
    );
  }

  Future<void> _submit() async {
    if (_accountNoCtrl.text.trim().isEmpty) {
      _showSnack('Please enter account number'); return;
    }
    if (_accountNoCtrl.text.trim() != _reAccountNoCtrl.text.trim()) {
      _showSnack('Account numbers do not match'); return;
    }
    if (_bankNameCtrl.text.trim().isEmpty) {
      _showSnack('Please enter bank name'); return;
    }
    if (_accountHolderCtrl.text.trim().isEmpty) {
      _showSnack('Please enter account holder name'); return;
    }
    if (_ifscCtrl.text.trim().isEmpty) {
      _showSnack('Please enter IFSC code'); return;
    }

    setState(() => _isLoading = true);

    try {
      final token = await _storage.read(key: 'auth_token');

      final uri     = Uri.parse('${_baseUrl}astrologer_api/bank_acc_request');
      final request = http.MultipartRequest('POST', uri);

      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.fields['account_type']        = 'Savings';
      request.fields['account_holder_name'] = _accountHolderCtrl.text.trim();
      request.fields['account_no']          = _accountNoCtrl.text.trim();
      request.fields['bank']                = _bankNameCtrl.text.trim();
      request.fields['ifsc']                = _ifscCtrl.text.trim().toUpperCase();

      if (_proofFile != null) {
        request.files.add(await http.MultipartFile.fromPath('proof_image', _proofFile!.path));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final json     = jsonDecode(response.body);

      if (response.statusCode == 200 && json['result'] == true) {
        _showSnack('Request submitted successfully', success: true);
        if (mounted) Navigator.pop(context);
      } else {
        _showSnack(json['message'] ?? 'Submission failed');
      }
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: success ? const Color(0xFF2E9E5B) : AppTheme.divinMagenta,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Enter Bank Details', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Form card ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.border),
                boxShadow: [
                  BoxShadow(color: AppTheme.divinPurple.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 5)),
                ],
              ),
              child: Column(
                children: [
                  _textField('Enter Account Number *', c: c, controller: _accountNoCtrl, keyboardType: TextInputType.number),
                  _textField('Re-enter Account Number *', c: c, controller: _reAccountNoCtrl, keyboardType: TextInputType.number),
                  _textField('Enter Bank Name *', c: c, controller: _bankNameCtrl),
                  _textField('Account Holder Name *', c: c, controller: _accountHolderCtrl),
                  _textField('Enter IFSC Code *', c: c, controller: _ifscCtrl, textCapitalization: TextCapitalization.characters, isLast: true),
                ],
              ),
            ),

            const SizedBox(height: 22),

            Row(
              children: [
                Icon(Icons.description_rounded, size: 15, color: AppTheme.divinPurple),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Bank Account proof (Cancel Cheque / Pass Book) *',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: c.text),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Proof image picker box ──────────────────────────────
            GestureDetector(
              onTap: _pickFile,
              child: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _proofFile == null ? c.toggleBg : null,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _proofFile != null ? AppTheme.divinPurple.withOpacity(0.3) : c.border,
                    width: _proofFile != null ? 1.4 : 1,
                  ),
                ),
                child: _proofFile != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.file(_proofFile!, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 8, right: 8,
                            child: GestureDetector(
                              onTap: () => setState(() => _proofFile = null),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.divinMagenta,
                                  shape: BoxShape.circle,
                                  boxShadow: [BoxShadow(color: AppTheme.divinMagenta.withOpacity(0.4), blurRadius: 6, offset: const Offset(0, 2))],
                                ),
                                padding: const EdgeInsets.all(5),
                                child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 46, height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinPurple]),
                              ),
                              child: const Icon(Icons.upload_file_rounded, color: Colors.white, size: 20),
                            ),
                            const SizedBox(height: 10),
                            Text('Choose File', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 13)),
                            const SizedBox(height: 3),
                            Text('Tap to upload', style: TextStyle(color: c.subText, fontSize: 11)),
                          ],
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: _isLoading ? null : const LinearGradient(colors: [AppTheme.divinGolden, AppTheme.divinOrange]),
                  color: _isLoading ? c.toggleBg : null,
                  boxShadow: _isLoading
                      ? null
                      : [BoxShadow(color: AppTheme.divinGolden.withOpacity(0.4), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: _isLoading
                      ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: c.subText))
                      : const Text('Submit', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textField(
    String hint, {
    required AppColors c,
    TextEditingController? controller,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        style: TextStyle(color: c.text, fontSize: 14.5),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: c.subText, fontSize: 13.5),
          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: c.border)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppTheme.divinGolden, width: 1.6)),
        ),
      ),
    );
  }
}