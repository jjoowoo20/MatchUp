import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../core/i18n.dart';

/// 회원가입 화면. 가입하면 바로 로그인되고 true 를 돌려주며 닫힌다.
/// 입력 규칙은 서버(server/src/routes/auth.js)와 같게 맞춰야 함.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _nickname = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  bool _loading = false;
  String? _error;

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    for (final c in [_email, _nickname, _password, _passwordConfirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.register(
        email: _email.text.trim(),
        password: _password.text,
        nickname: _nickname.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label, [String? helper]) =>
        InputDecoration(labelText: label, helperText: helper);

    return Scaffold(
      appBar: AppBar(title: Text(tr('회원가입', 'Sign up'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: deco(tr('이메일', 'Email')),
                      validator: (v) => _emailRe.hasMatch(v?.trim() ?? '')
                          ? null
                          : tr('이메일 형식이 올바르지 않습니다', 'Invalid email address'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nickname,
                      textInputAction: TextInputAction.next,
                      decoration: deco(
                        tr('닉네임', 'Nickname'),
                        tr('2~20자', '2-20 characters'),
                      ),
                      validator: (v) {
                        final len = v?.trim().length ?? 0;
                        return len < 2 || len > 20
                            ? tr(
                                '닉네임은 2~20자로 입력하세요',
                                'Nickname must be 2-20 characters',
                              )
                            : null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                      decoration: deco(
                        tr('비밀번호', 'Password'),
                        tr('8자 이상', 'At least 8 characters'),
                      ),
                      validator: (v) {
                        final len = v?.length ?? 0;
                        return len < 8 || len > 72
                            ? tr(
                                '비밀번호는 8~72자로 입력하세요',
                                'Password must be 8-72 characters',
                              )
                            : null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordConfirm,
                      obscureText: true,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: deco(tr('비밀번호 확인', 'Confirm password')),
                      validator: (v) => v != _password.text
                          ? tr('비밀번호가 일치하지 않습니다', 'Passwords do not match')
                          : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(tr('가입하기', 'Sign up')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
