import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:api_rest/core/app_routes.dart';
import 'package:api_rest/data/models/auth_model.dart';
import 'package:api_rest/main.dart';
import 'package:api_rest/presentation/authentication/screens/login_screen.dart'
    as current_login;
import 'package:api_rest/presentation/authentication/widgets/login_form.dart';
import 'package:api_rest/presentation/providers/theme_provider.dart';
import 'package:api_rest/presentation/screens/recuperar_clave_screen.dart';

void main() {
  test('AuthModel soporta aliases y estructura anidada del backend', () {
    final auth = AuthModel.fromJson({
      'data': {
        'access_token': 'jwt-token',
        'user': {
          'id': '42',
          'name': 'Admin',
          'email': 'admin@gmail.com',
          'last_name': null,
          'role': {'name': 'Administrador'},
          'permissions': [
            {'permission': 'Ventas', 'privilege': 'Consultar'},
          ],
        },
      },
    });

    expect(auth.token, 'jwt-token');
    expect(auth.idUsuario, 42);
    expect(auth.nombre, 'Admin');
    expect(auth.apellido, isEmpty);
    expect(auth.correo, 'admin@gmail.com');
    expect(auth.rol, 'Administrador');
    expect(auth.puede('Ventas', 'Consultar'), isTrue);
  });

  test('AuthModel devuelve un error claro si faltan datos esenciales', () {
    expect(
      () => AuthModel.fromJson({
        'token': 'jwt-token',
        'usuario': {'id_usuario': null, 'nombre': 'Admin'},
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('id del usuario'),
        ),
      ),
    );
  });

  testWidgets('el atajo demo actualiza el correo enviado al login', (
    tester,
  ) async {
    String? submittedEmail;
    String? submittedPassword;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoginForm(
            onSubmit: (email, password) async {
              submittedEmail = email;
              submittedPassword = password;
              return null;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('admin@gmail.com'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).last, 'fresas123');
    await tester.tap(find.text('Ingresar al sistema'));
    await tester.pumpAndSettle();

    expect(submittedEmail, 'admin@gmail.com');
    expect(submittedPassword, 'fresas123');
  });

  testWidgets('un error inesperado del login libera la carga y se muestra', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoginForm(
            onSubmit: (_, _) async => throw Exception('request failed'),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, 'admin@gmail.com');
    await tester.enterText(find.byType(TextFormField).last, 'fresas123');
    await tester.tap(find.text('Ingresar al sistema'));
    await tester.pumpAndSettle();

    final error = tester.widget<Text>(
      find.textContaining(
        'Error interno al iniciar sesión: Exception: request failed',
      ),
    );
    expect(error.data, contains('#0 '));
    expect(
      error.data!.split('\n').where((line) => line.startsWith('#')),
      hasLength(3),
    );
    expect(find.text('Ingresar al sistema'), findsOneWidget);
  });

  testWidgets('login no actualiza estado al desmontarse durante el submit', (
    tester,
  ) async {
    final submitResult = Completer<String?>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoginForm(onSubmit: (_, _) => submitResult.future),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, 'admin@gmail.com');
    await tester.enterText(find.byType(TextFormField).last, 'fresas123');
    await tester.tap(find.text('Ingresar al sistema'));
    await tester.pump();

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    submitResult.complete(null);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('el enlace de recuperación abre el flujo existente', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(FresasApp(themeProvider: ThemeProvider()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).initialRoute,
      '/',
    );
    await tester.ensureVisible(find.text('¿Olvidaste tu contraseña?'));
    await tester.tap(find.text('¿Olvidaste tu contraseña?'));
    await tester.pumpAndSettle();

    expect(find.byType(RecuperarClaveScreen), findsOneWidget);
    expect(find.text('Recuperación de contraseña'), findsOneWidget);

    FresasApp.navigatorKey.currentState!.pushNamed(AppRoutes.login);
    await tester.pumpAndSettle();
    expect(find.byType(current_login.LoginScreen), findsOneWidget);
  });
}
