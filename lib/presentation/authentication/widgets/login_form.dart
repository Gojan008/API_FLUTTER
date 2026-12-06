import 'package:material_ui/material_ui.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_validators.dart';
import '../../../core/theme/app_colors.dart';

class LoginForm extends StatefulWidget {
  final Future<String?> Function(String email, String password) onSubmit;
  final VoidCallback? onForgotPassword;

  const LoginForm({super.key, required this.onSubmit, this.onForgotPassword});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    String? error;
    try {
      error = await widget.onSubmit(_emailCtrl.text.trim(), _passwordCtrl.text);
    } on ApiException catch (e, stackTrace) {
      debugPrint('LoginForm API error: $e\n$stackTrace');
      error = e.message;
    } catch (e, stackTrace) {
      debugPrint('LoginForm unexpected error: $e\n$stackTrace');
      error =
          'Error interno al iniciar sesión: $e\n${_firstStackLines(stackTrace)}';
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = error;
        });
      }
    }
  }

  String _firstStackLines(StackTrace stackTrace) =>
      stackTrace.toString().split('\n').take(3).join('\n');

  void _fillDemoEmail(String email) {
    _emailCtrl.value = TextEditingValue(
      text: email,
      selection: TextSelection.collapsed(offset: email.length),
    );
    setState(() => _errorMessage = null);
    _passwordFocus.requestFocus();
  }

  InputDecoration _buildDecoration({required String hint, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
      filled: true,
      fillColor: AppColors.cardSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderLight, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: AppColors.strawberryRedFocus,
          width: 1.6,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'CORREO ELECTRÓNICO',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: _emailFocus.hasFocus
                  ? const [
                      BoxShadow(
                        color: AppColors.strawberryHalo,
                        blurRadius: 0,
                        spreadRadius: 3.5,
                      ),
                    ]
                  : const [],
            ),
            child: TextFormField(
              controller: _emailCtrl,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              decoration: _buildDecoration(hint: 'admin@fresas.com'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingresa tu correo electrónico';
                }
                return AuthValidators.validarCorreo(value);
              },
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'CONTRASEÑA',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: _passwordFocus.hasFocus
                  ? const [
                      BoxShadow(
                        color: AppColors.strawberryHalo,
                        blurRadius: 0,
                        spreadRadius: 3.5,
                      ),
                    ]
                  : const [],
            ),
            child: TextFormField(
              controller: _passwordCtrl,
              focusNode: _passwordFocus,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleLogin(),
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
              decoration: _buildDecoration(
                hint: '••••••••',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ingresa tu contraseña';
                }
                return null;
              },
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF5C2C7)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage ?? '',
                      style: const TextStyle(
                        color: Color(0xFFB02A37),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.strawberryRed,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.strawberryRed.withValues(
                  alpha: 0.6,
                ),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Ingresar al sistema',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          if (widget.onForgotPassword != null) ...[
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: _isLoading ? null : widget.onForgotPassword,
                child: const Text(
                  '¿Olvidaste tu contraseña?',
                  style: TextStyle(
                    color: AppColors.strawberryRed,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Demo: ',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              _DemoLink(
                email: 'admin@fresas.com',
                onTap: () => _fillDemoEmail('admin@fresas.com'),
              ),
              const Text(
                ' · ',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              _DemoLink(
                email: 'admin@gmail.com',
                onTap: () => _fillDemoEmail('admin@gmail.com'),
              ),
              const Text(
                ' · ',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              _DemoLink(
                email: 'ventas@fresas.com',
                onTap: () => _fillDemoEmail('ventas@fresas.com'),
              ),
              const Text(
                ' · ',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              _DemoLink(
                email: 'operario@fresas.com',
                onTap: () => _fillDemoEmail('operario@fresas.com'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DemoLink extends StatelessWidget {
  final String email;
  final VoidCallback onTap;

  const _DemoLink({required this.email, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          email,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
