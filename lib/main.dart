import 'package:material_ui/material_ui.dart';

import 'providers/app_dependencies.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final dependencies = AppDependencies.local();

  runApp(SplitPayApp(dependencies: dependencies));
}

/// Aplicación principal de Split Pay.
class SplitPayApp extends StatelessWidget {
  final AppDependencies? dependencies;

  const SplitPayApp({super.key, this.dependencies});

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Split Pay',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F7FB),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C3FE8)),
        fontFamily: 'Roboto',
      ),
      home: const LoginScreen(),
    );

    // Las pruebas pueden iniciar la interfaz sin inicializar plugins.
    // La aplicación real recibe las dependencias desde main().
    final appDependencies = dependencies;

    if (appDependencies == null) {
      return app;
    }

    return AppDependenciesScope(dependencies: appDependencies, child: app);
  }
}

/// Permite que las pantallas accedan a las dependencias de la aplicación.
class AppDependenciesScope extends InheritedWidget {
  final AppDependencies dependencies;

  const AppDependenciesScope({
    super.key,
    required this.dependencies,
    required super.child,
  });

  static AppDependencies of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppDependenciesScope>();

    assert(
      scope != null,
      'No se encontró AppDependenciesScope en el árbol de widgets.',
    );

    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppDependenciesScope oldWidget) {
    return dependencies != oldWidget.dependencies;
  }
}
