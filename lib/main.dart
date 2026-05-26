import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/fcm_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/registro_screen.dart';
import 'screens/cliente/home_screen.dart';
import 'screens/transportista/home_transportista_screen.dart';
import 'screens/proveedor/home_proveedor_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyCXekc41FyCZQx_a6YO_nlgsvmxSdypg1U',
      appId: '1:539366221403:android:276f1383fb5c601460817e',
      messagingSenderId: '539366221403',
      projectId: 'petgo-2e222',
      storageBucket: 'petgo-2e222.firebasestorage.app',
    ),
  );
  runApp(const PetGoApp());
}

class PetGoApp extends StatelessWidget {
  const PetGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PetGo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF533AB7)),
        textTheme: GoogleFonts.nunitoTextTheme(),
        useMaterial3: true,
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/registro': (context) => const RegistroScreen(),
        '/home': (context) => const HomeScreen(),
        '/home_transportista': (context) => const HomeTransportistaScreen(),
        '/home_proveedor': (context) => const HomeProveedorScreen(),
      },
    );
  }
}
