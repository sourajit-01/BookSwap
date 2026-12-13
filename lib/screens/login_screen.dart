import 'package:material_ui/material_ui.dart';

import '../core/app_exception.dart';
import '../core/validators.dart';
import '../services/auth_service.dart';
import '../widgets/auth_page_frame.dart';
import '../widgets/app_text_field.dart';
import '../widgets/loading_button.dart';
import '../widgets/ui_helpers.dart';
import 'signup_screen.dart';
import 'password_recovery_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final _authService = AuthService();

  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    // Run every validator; stop if any field is invalid.
    if (_isLoading || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      await _authService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      // Success: AuthGate is listening to Firebase Auth and switches to the
      // main screen by itself, so there is nothing to navigate to here.
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthPageFrame(
        title: 'Welcome back',
        description: 'Your next good read is waiting.',
        content: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _emailController,
                  label: 'Email address',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  enabled: !_isLoading,
                  validator: Validators.email,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _passwordController,
                  label: 'Password',
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  enabled: !_isLoading,
                  validator: Validators.password,
                  onSubmitted: (_) => _login(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => PasswordRecoveryScreen(
                                  initialEmail: _emailController.text.trim(),
                                ),
                              ),
                            ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const SizedBox(height: 3),
                LoadingButton(
                  label: 'Sign in',
                  isLoading: _isLoading,
                  icon: Icons.arrow_forward_rounded,
                  onPressed: _login,
                ),
              ],
            ),
          ),
        ),
        footer: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('New to BookSwap?'),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(builder: (_) => const SignupScreen()),
                      ),
              child: const Text('Create account'),
            ),
          ],
        ),
      );
}
