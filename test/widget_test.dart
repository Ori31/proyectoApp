import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_app/providers/auth_provider.dart';
import 'package:market_app/screens/login_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('LoginScreen muestra los campos y botón de Login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
  });
}
