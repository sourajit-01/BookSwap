import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'core/appearance.dart';
import 'core/constants.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';

/// App entry point. Firebase must be initialised before `runApp`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    // Most likely `flutterfire configure` has not been run yet.
    runApp(_FirebaseSetupErrorApp(message: error.toString()));
    return;
  }

  final appearance = await BookAppearance.load();
  runApp(BookSwapApp(appearance: appearance));
}

/// Hosts the explicit in-app light/dark preference above every route.
class BookSwapApp extends StatefulWidget {
  const BookSwapApp({super.key, this.appearance});
  final BookAppearance? appearance;

  @override
  State<BookSwapApp> createState() => _BookSwapAppState();
}

class _BookSwapAppState extends State<BookSwapApp> {
  late final BookAppearance _appearance = widget.appearance ?? BookAppearance();

  @override
  void dispose() {
    if (widget.appearance == null) _appearance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BookAppearanceScope(
        appearance: _appearance,
        child: ListenableBuilder(
            listenable: _appearance,
            builder: (context, _) => MaterialApp(
                  title: AppConstants.appName,
                  debugShowCheckedModeBanner: false,
                  theme: AppTheme.light,
                  darkTheme: AppTheme.dark,
                  themeMode: _appearance.mode,
                  home: const SplashScreen(),
                )),
      );
}

/// Friendly screen shown when Firebase fails to start (instead of a red error).
class _FirebaseSetupErrorApp extends StatelessWidget {
  const _FirebaseSetupErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.settings_suggest_outlined, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    'Firebase is not set up yet',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(message, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
