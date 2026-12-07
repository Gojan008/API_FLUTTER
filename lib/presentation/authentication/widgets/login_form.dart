import 'package:material_ui/material_ui.dart';

import '../../../core/api_client.dart';
import '../../../core/auth_validators.dart';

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

  InputDecoration _buildDecoration({
    required String hint,
    required ColorScheme colors,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 15),
      filled: true,
      fillColor: colors.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.outlineVariant, width: 1.2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.error, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.error, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CORREO ELECTRÓNICO',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ).copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: _emailFocus.hasFocus
                  ? [
                      BoxShadow(
                        color: colors.tertiary.withValues(alpha: 0.12),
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
              style: TextStyle(
                fontSize: 16,
                color: colors.onSurface,
                fontWeight: FontWeight.w500,
              ),
              decoration: _buildDecoration(
                hint: 'admin@fresas.com',
                colors: colors,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingresa tu correo electrónico';
                }
                return AuthValidators.validarCorreo(value);
              },
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'CONTRASEÑA',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ).copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: _passwordFocus.hasFocus
                  ? [
                      BoxShadow(
                        color: colors.tertiary.withValues(alpha: 0.12),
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
              style: TextStyle(fontSize: 16, color: colors.onSurface),
              decoration: _buildDecoration(
                hint: '••••••••',
                colors: colors,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: colors.onSurfaceVariant,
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
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.error),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: colors.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage ?? '',
                      style: TextStyle(
                        color: colors.onErrorContainer,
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
                backgroundColor: colors.tertiary,
                foregroundColor: colors.onTertiary,
                disabledBackgroundColor: colors.tertiary.withValues(alpha: 0.6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.onTertiary,
                        ),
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
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Demo: ',
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
              _DemoLink(
                email: 'admin@fresas.com',
                onTap: () => _fillDemoEmail('admin@fresas.com'),
              ),
              Text(
                ' · ',
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
              _DemoLink(
                email: 'admin@gmail.com',
                onTap: () => _fillDemoEmail('admin@gmail.com'),
              ),
              Text(
                ' · ',
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
              _DemoLink(
                email: 'ventas@fresas.com',
                onTap: () => _fillDemoEmail('ventas@fresas.com'),
              ),
              Text(
                ' · ',
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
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
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(email, style: TextStyle(fontSize: 12, color: color)),
      ),
    );
  }
}
