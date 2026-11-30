# Market App (Flutter)

Aplicación móvil en Flutter conectada a Firebase Authentication y a la API REST de Spring Boot (`spring-boot-backend`).

## Configuración inicial

1. Copia la plantilla de Firebase y coloca tus llaves reales:
   ```bash
   cp lib/firebase_options.example.dart lib/firebase_options.dart
   ```
   > `lib/firebase_options.dart`, `google-services.json` y `GoogleService-Info.plist` están protegidos en `.gitignore` y **no** deben subirse al repositorio.

2. Coloca tu animación Rive del osito en:
   ```text
   assets/animated_login_character.riv
   ```

3. Instala dependencias y ejecuta en emulador Android o dispositivo físico:
   ```bash
   flutter pub get
   flutter run
   ```

   Para dispositivo físico conectado a la misma red Wi-Fi, especifica la IP local de tu servidor Spring Boot:
   ```bash
   flutter run --dart-define=API_BASE_URL=http://192.168.1.X:8090
   ```
