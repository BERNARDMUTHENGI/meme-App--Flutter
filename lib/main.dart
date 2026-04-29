import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:memes_app/views/login.dart';
import 'package:memes_app/views/meme_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:memes_app/views/meme_screen.dart';
import 'package:memes_app/views/verify_email.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'global.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:memes_app/interstitial_ads.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Lock orientation to portrait mode
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  MobileAds.instance.initialize();
  InterstitialAdManager.loadAd();
  await FirebaseAppCheck.instance.activate(
    webProvider: ReCaptchaV3Provider('recaptcha-v3-site-key'),
    androidProvider: AndroidProvider.debug,
    appleProvider: AppleProvider.appAttest,
  );

  runApp(const MyApp());
}


class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  User? _user;
  bool isEmailVerified = true;

  @override
  void initState() {
    super.initState();
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      setState(() {
        _user = user;
        if (_user != null && !_user!.isAnonymous) {
          isEmailVerified = _user!.emailVerified;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: "Meme App",
      theme: ThemeData(primarySwatch: Colors.blue),
      routerConfig: _buildRouter(),
      debugShowCheckedModeBanner: false,
    );
  }

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: '/',
      navigatorKey: navigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) {
            if (_user == null) {
              return LoginPage(key: UniqueKey());
            } else if (!isEmailVerified) {
              return VerifyAccount(user: _user!);
            } else {
              return MemePage(key: UniqueKey());
            }
          },
        ),
        GoRoute(
          path: 'meme',
          builder: (context, state) {
            final memeID = state.uri.queryParameters['memeID'];
            if (memeID == null) {
              return Scaffold(
                appBar: AppBar(title: const Text("Error")),
                body: const Center(child: Text("Meme ID not provided")),
              );
            }
            return MemeScreen(memeID: memeID);
          },
        ),
      ],
    );
  }
}
