import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/page_background.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _notesController;
  late TextEditingController _birthdayController;
  String _gender = 'female';
  String? _avatarUrl;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final member = Provider.of<AuthProvider>(context, listen: false).member;
    _nameController = TextEditingController(text: member?['name'] ?? '');
    _notesController = TextEditingController(text: member?['notes'] ?? '');
    _birthdayController = TextEditingController(text: member?['birthday']?.toString().split('T')[0] ?? '');
    _gender = member?['gender'] ?? 'female';
    _avatarUrl = member?['avatar'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _birthdayController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _submitting = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    final success = await authProvider.updateProfile({
      'name': _nameController.text,
      'gender': _gender,
      'birthday': _birthdayController.text,
      'notes': _notesController.text,
      'avatar': _avatarUrl,
    });

    if (mounted) {
      setState(() => _submitting = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('资料更新成功'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('更新失败，请稍后再试'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF332D2B)),
        ),
        title: const Text('修改资料', 
          style: TextStyle(color: Color(0xFF332D2B), fontWeight: FontWeight.w900, fontSize: 18)
        ),
      ),
      body: PageBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Stack(
                    children: [
                      GestureDetector(
                        onTap: () {
                          // 🌟 模拟换头像：点击随机切换一个 Dicebear 头像 🌟
                          setState(() {
                            _avatarUrl = 'https://api.dicebear.com/7.x/avataaars/svg?seed=${DateTime.now().millisecondsSinceEpoch}';
                          });
                        },
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: const Color(0xFFFEEDE5),
                          backgroundImage: (_avatarUrl != null && _avatarUrl!.isNotEmpty) 
                            ? NetworkImage(_avatarUrl!) 
                            : null,
                          child: (_avatarUrl == null || _avatarUrl!.isEmpty) ? Text(
                            _nameController.text.isNotEmpty ? _nameController.text[0] : '?',
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.primaryColor),
                          ) : null,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                
                _buildFieldLabel('真实姓名'),
                TextFormField(
                  controller: _nameController,
                  decoration: _inputDecoration('请输入姓名'),
                  validator: (v) => v!.isEmpty ? '姓名不能为空' : null,
                ),
                const SizedBox(height: 24),

                _buildFieldLabel('性别'),
                Row(
                  children: [
                    _genderOption('女', 'female'),
                    const SizedBox(width: 16),
                    _genderOption('男', 'male'),
                  ],
                ),
                const SizedBox(height: 24),

                _buildFieldLabel('生日'),
                TextFormField(
                  controller: _birthdayController,
                  readOnly: true,
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      _birthdayController.text = date.toString().split(' ')[0];
                    }
                  },
                  decoration: _inputDecoration('点击选择生日').copyWith(
                    suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
                  ),
                ),
                const SizedBox(height: 24),

                _buildFieldLabel('个性备注'),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: _inputDecoration('介绍一下自己吧...'),
                ),
                
                const SizedBox(height: 60),
                const SizedBox(height: 60), // 增加底部边距兼容性
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: _submitting 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('保存修改', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF7A7471))),
    );
  }

  Widget _genderOption(String label, String value) {
    final isSelected = _gender == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _gender = value),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? AppTheme.primaryColor : const Color(0xFFF0EBE8)),
          ),
          child: Text(label, style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF332D2B),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500
          )),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFB5B0AE), fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFF0EBE8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.primaryColor),
      ),
    );
  }
}
