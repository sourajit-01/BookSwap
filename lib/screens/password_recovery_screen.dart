import 'package:material_ui/material_ui.dart';

import '../core/app_exception.dart';
import '../core/validators.dart';
import '../services/auth_service.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_page_frame.dart';
import '../widgets/loading_button.dart';
import '../widgets/ui_helpers.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  late final AuthService _auth = AuthService();
  bool _busy = false;
  bool _submitted = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      await _auth.sendPasswordReset(_email.text);
      if (mounted) setState(() => _submitted = true);
    } catch (error) {
      if (mounted) showAppSnackBar(context, errorMessage(error), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthPageFrame(
        title: _submitted ? 'Check your inbox' : 'Reset your password',
        description: _submitted
            ? 'If a BookSwap account exists for that email, a reset link is on its way.'
            : 'Enter the email you use for BookSwap. We’ll send a link to reset your password.',
        eyebrow: 'ACCOUNT RECOVERY',
        showBack: true,
        content: _submitted
            ? OutlinedButton(
                onPressed: () => setState(() => _submitted = false),
                child: const Text('Use a different email'),
              )
            : Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _email,
                      label: 'Email address',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.done,
                      enabled: !_busy,
                      validator: Validators.email,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 17),
                    LoadingButton(
                      label: 'Send reset link',
                      icon: Icons.arrow_forward_rounded,
                      isLoading: _busy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
      );
}
