# Market App (Flutter)

Aplicación móvil Android/iOS en Flutter conectada a Firebase Authentication, API REST de Spring Boot (`spring-boot-backend`), Supabase Storage (cámara y galería) y Stripe (modo Test).

## Configuración inicial

1. **Firebase:** copia la plantilla y coloca tus llaves reales (o usa `flutterfire configure`):
   ```bash
   cp lib/firebase_options.example.dart lib/firebase_options.dart
   ```
   > `lib/firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist` y `.env` están protegidos en `.gitignore` y **no** deben subirse al repositorio.

2. **Variables de entorno (`.env`):** copia `.env.example` a `.env` y completa tus credenciales:
   ```bash
   cp .env.example .env
   ```
   - `SUPABASE_URL` y `SUPABASE_ANON_KEY`: URL y llave pública `anon` de tu proyecto Supabase.
   - `SUPABASE_STORAGE_BUCKET`: por defecto `product-images`.
   - `STRIPE_PUBLISHABLE_KEY`: tu llave pública de pruebas (`pk_test_...`).

3. **Configurar el bucket público en Supabase Storage:**
   - En **Supabase Dashboard → Storage → New bucket**, crea el bucket `product-images` marcándolo como **Public bucket**.
   - En **Storage → Policies**, agrega una política sobre `storage.objects` para el bucket `product-images` permitiendo `SELECT` e `INSERT` al rol `anon` (para que Flutter pueda subir imágenes directamente y mostrar sus URLs públicas).

4. **Instalar dependencias y ejecutar en emulador Android/iOS o dispositivo físico:**
   ```bash
   flutter pub get
   flutter run
   ```

   Para dispositivo físico conectado a la misma red Wi-Fi, configura `API_BASE_URL` en `.env` o pásala al ejecutar:
   ```bash
   flutter run --dart-define=API_BASE_URL=http://192.168.1.X:8090
   ```
