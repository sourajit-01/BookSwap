import 'package:bookswap/core/app_theme.dart';
import 'package:bookswap/screens/login_screen.dart';
import 'package:bookswap/screens/password_recovery_screen.dart';
import 'package:bookswap/screens/signup_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sign in navigates to branded password recovery and signup', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    final email = find.byType(TextFormField).first;
    await tester.enterText(email, 'reader@example.com');

    final showPassword = find.byTooltip('Show password');
    await tester.ensureVisible(showPassword);
    await tester.tap(showPassword);
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);

    final forgot = find.text('Forgot password?');
    await tester.ensureVisible(forgot);
    await tester.tap(forgot);
    await tester.pumpAndSettle();
    expect(find.byType(PasswordRecoveryScreen), findsOneWidget);
    final resetEmail = tester.widget<EditableText>(
      find.byType(EditableText).first,
    );
    expect(resetEmail.controller.text, 'reader@example.com');

    await tester.tap(find.text('Back to sign in'));
    await tester.pumpAndSettle();
    final signup = find.text('Create account');
    await tester.ensureVisible(signup);
    await tester.tap(signup);
    await tester.pumpAndSettle();
    expect(find.byType(SignupScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('auth remains scrollable on compact larger-text screens', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.3),
          ),
          child: child!,
        ),
        home: const SignupScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
