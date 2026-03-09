import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/config/supabase_config.dart';
import 'services/notification_service.dart';

// SCREENS - Archivos en lib/presentation/views/
import 'presentation/views/auth/splash_screen.dart';
import 'presentation/views/auth/login_screen.dart';
import 'presentation/views/auth/register_screen.dart';
import 'presentation/views/home/home_screen.dart';
import 'presentation/views/profile/profile_screen.dart';
import 'presentation/views/auth/reset_password_screen.dart';

// VIEWS - Archivos en lib/presentation/views/
import 'presentation/views/events/events_screen.dart';
import 'presentation/views/routes/rutas_screen.dart';
import 'presentation/views/routes/saved_routes_screen.dart';
import 'presentation/views/talleres/talleres_screen.dart';
import 'presentation/views/community/community_screen.dart';
import 'presentation/views/routes/map_picker_screen.dart';
import 'presentation/views/grupos/grupos_screen.dart';
import 'presentation/views/events/event_detail_screen.dart';

// BLOCS - Arquitectura BLoC + MVVM
import 'presentation/blocs/auth/auth/auth_bloc.dart';

/// Handler de mensajes FCM en background/terminated — debe ser top-level.
/// Para mensajes con payload 'notification', FCM muestra la notificación
/// automáticamente. Este handler cubre mensajes data-only.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundMessageHandler(RemoteMessage message) async {
  await Firebase.initializeApp();

  // Solo actuar si NO hay notification payload (data-only message)
  if (message.notification != null) return;

  final plugin = FlutterLocalNotificationsPlugin();
  const channel = AndroidNotificationChannel(
    'eventos_channel',
    'Eventos MotoConnect',
    importance: Importance.high,
  );
  await plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  final eventId = message.data['event_id'] ?? '';
  final notifId = eventId.isNotEmpty
      ? eventId.hashCode.abs()
      : DateTime.now().millisecondsSinceEpoch.remainder(100000);

  await plugin.show(
    notifId,
    message.data['title'] ?? 'Nuevo Evento',
    message.data['body'] ?? '',
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'eventos_channel',
        'Eventos MotoConnect',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa Firebase (requerido por firebase_messaging)
  await Firebase.initializeApp();

  // Registra handler de mensajes FCM en background/terminated
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundMessageHandler);

  // Inicializa el formato de fechas para español
  await initializeDateFormatting('es_ES', null);

  // Inicializa Supabase usando SupabaseConfig
  await SupabaseConfig.initialize(
    url: 'https://otxzwutudsruildrtuzy.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im90eHp3dXR1ZHNydWlsZHJ0dXp5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI4NDk2OTIsImV4cCI6MjA3ODQyNTY5Mn0.cAfcpSPDGdfDDNbk6bq6KiGdzuQhsOLUAcGz7dNwE5w',
  );

  // MultiBlocProvider para gestión de estado con BLoC
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(create: (_) => AuthBloc()),
        // Agregar más BLoCs globales aquí conforme se migren
      ],
      child: const MotoConnectApp(),
    ),
  );

  // Inicializa notificaciones DESPUÉS de runApp para que el Activity
  // de Android esté activo cuando se soliciten permisos y el token FCM
  await NotificationService.instance.initialize();
}

class MotoConnectApp extends StatefulWidget {
  const MotoConnectApp({super.key});

  @override
  State<MotoConnectApp> createState() => _MotoConnectAppState();
}

class _MotoConnectAppState extends State<MotoConnectApp> {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    // Manejar notificación que abrió la app desde estado terminado.
    // Se ejecuta tras el primer frame para que el navigator esté listo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.instance.checkInitialMessage();
    });

    // Inicializar deep links para reset de contraseña
    _initDeepLinks();
  }

  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();

    // Verificar si la app fue abierta por un deep link
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }
    } catch (e) {
      debugPrint('Error al obtener deep link inicial: $e');
    }

    // Escuchar deep links mientras la app está abierta
    _linkSubscription = _appLinks.uriLinkStream.listen(
      _handleDeepLink,
      onError: (err) {
        debugPrint('Error en deep link stream: $err');
      },
    );
  }

  void _handleDeepLink(Uri uri) {
    // Verificar si es un callback de reset de contraseña
    // El URI será: io.supabase.motoconnect://reset-callback#access_token=...
    if (uri.host == 'reset-callback') {
      // Supabase ya maneja la sesión automáticamente con el token del fragment
      // Navegar a la pantalla de nueva contraseña
      navigatorKey.currentState?.pushNamedAndRemoveUntil(
        '/reset-password',
        (route) => false,
      );
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'MotoConnect',
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Colors.orangeAccent,
        colorScheme: const ColorScheme.dark(
          primary: Colors.orangeAccent,
          secondary: Colors.amberAccent,
          surface: Color(0xFF1E1E1E),
          error: Colors.redAccent,
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1F1F1F),
          elevation: 0,
          titleTextStyle: TextStyle(
            color: Colors.orangeAccent,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: Colors.orangeAccent),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orangeAccent,
            foregroundColor: Colors.black,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: Colors.orangeAccent),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Colors.orangeAccent,
          foregroundColor: Colors.black,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF222222),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.black.withValues(alpha: 0.4),
          hintStyle: const TextStyle(color: Colors.grey),
          labelStyle: const TextStyle(color: Colors.orangeAccent),
          prefixIconColor: Colors.orangeAccent,
          suffixIconColor: Colors.orangeAccent,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: const BorderSide(color: Colors.grey, width: 1.0),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide: const BorderSide(
              color: Colors.orangeAccent,
              width: 2.0,
            ),
          ),
          errorStyle: const TextStyle(color: Colors.redAccent),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Colors.orangeAccent,
        ),
      ),

      // Ruta inicial
      initialRoute: '/splash',

      // Definición de rutas
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/registro': (context) => const RegistroScreen(),
        '/home': (context) => const HomeScreen(),
        '/perfil': (context) => const PerfilScreen(),
        '/eventos': (context) => const EventosScreen(),
        '/rutas': (context) {
          final arguments = ModalRoute.of(context)?.settings.arguments;
          Map<String, dynamic>? rutaInicialArgs;
          if (arguments != null && arguments is Map<String, dynamic>) {
            rutaInicialArgs = arguments;
          }
          return RutasScreen(rutaInicial: rutaInicialArgs);
        },
        '/rutas-recomendadas': (context) => const RutasRecomendadasScreen(),
        '/talleres': (context) => const TalleresScreen(),
        '/comunidad': (context) => const ComunidadScreen(),
        '/grupos': (context) => const GruposScreen(),
        '/reset-password': (context) => const ResetPasswordScreen(),
        '/evento-detalle': (context) {
          final eventId =
              ModalRoute.of(context)!.settings.arguments as String;
          return EventDetailScreen(eventId: eventId);
        },
        '/map-picker': (context) {
          final args =
              ModalRoute.of(context)?.settings.arguments
                  as Map<String, dynamic>?;
          return MapPickerScreen(
            initialPosition: args?['initialPosition'] as LatLng?,
            initialSearchQuery: args?['initialSearchQuery'] as String?,
          );
        },
      },
    );
  }
}
