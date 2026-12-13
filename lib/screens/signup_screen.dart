import 'package:material_ui/material_ui.dart';

import '../core/app_exception.dart';
import '../core/validators.dart';
import '../services/auth_service.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_page_frame.dart';
import '../widgets/loading_button.dart';
import '../widgets/ui_helpers.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final _authService = AuthService();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Closes this screen and returns to the root route (AuthGate), which by now
  /// is showing the main screen because the user is signed in.
  void _closeAfterSignIn() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _signUp() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      await _authService.signUp(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      showAppSnackBar(context, 'Account created. Welcome to BookSwap!');
      _closeAfterSignIn();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, errorMessage(error), isError: true);
      // If the account itself was created (e.g. only the profile write failed),
      // the user is already signed in, so leave this screen.
      if (_authService.currentUser != null) _closeAfterSignIn();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthPageFrame(
        title: 'Make room for a new read',
        description: 'Create an account to list books and find your next one.',
        eyebrow: 'JOIN BOOKSWAP',
        showBack: true,
        content: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _nameController,
                  label: 'Full name',
                  icon: Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  enabled: !_isLoading,
                  validator: Validators.name,
                ),
                const SizedBox(height: 12),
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
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !_isLoading,
                  validator: Validators.password,
                  onSubmitted: (_) => _signUp(),
                ),
                const SizedBox(height: 18),
                LoadingButton(
                  label: 'Create account',
                  isLoading: _isLoading,
                  onPressed: _signUp,
                ),
              ],
            ),
          ),
        ),
      );
}
