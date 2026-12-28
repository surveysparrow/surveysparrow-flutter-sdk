import 'dart:io';

import 'package:example/SpotCheckScreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:surveysparrow_flutter_sdk/ss_spotcheck_listener.dart';
import 'package:surveysparrow_flutter_sdk/surveysparrow.dart';

// Test hooks for the SpotCheck device tests: the launch intent's extras
// (from android MainActivity) override the config, like the Android example app's hooks.
Map<String, String?> e2eExtras = {};

late final SpotCheck spotCheck;

// Test hook: ss_opt_email / ss_opt_var go as options on the first trackScreen call only (SDK-011).
bool e2eOptionsSent = false;
void trackHome() {
  final email = e2eExtras['ss_opt_email'];
  final variable = e2eExtras['ss_opt_var'];
  if (e2eOptionsSent || (email == null && variable == null)) {
    spotCheck.trackScreen("SpotCheckScreen");
    return;
  }
  e2eOptionsSent = true;
  spotCheck.trackScreen("SpotCheckScreen",
      userDetails: {if (email != null) 'email': email}, variables: {if (variable != null) 'text_var': variable});
}

// Test hook (iOS): offline while Documents/ss_e2e_offline exists, as a simulator shares the Mac's network.
class E2eOffline extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    if (File('${e2eExtras['ss_docs']}/ss_e2e_offline').existsSync()) {
      throw const SocketException('offline (test)');
    }
    return super.createHttpClient(context);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isIOS) HttpOverrides.global = E2eOffline();
  try {
    e2eExtras = (await const MethodChannel('spotcheck_e2e/extras').invokeMapMethod<String, String?>('get')) ?? {};
  } catch (_) {}
  String? e(String key) => e2eExtras[key];
  final number = int.tryParse(e('ss_var_number') ?? '');
  spotCheck = SpotCheck(
      domainName: e('ss_domain') ?? "",
      targetToken: e('ss_token') ?? "",
      // Should Not Pass userDetails as const
      userDetails: {
        if (e('ss_email') != null) 'email': e('ss_email'),
        if (e('ss_first_name') != null) 'firstName': e('ss_first_name'),
        if (e('ss_last_name') != null) 'lastName': e('ss_last_name'),
        if (e('ss_mobile') != null) 'mobile': e('ss_mobile'),
      },
      variables: {
        if (e('ss_lang') != null) 'sparrowLang': e('ss_lang'),
        if (e('ss_var_text') != null) 'text_var': e('ss_var_text'),
        if (number != null) 'number_var': number,
      },
      customProperties: {
        if (e('ss_cp_plan') != null) 'plan': e('ss_cp_plan'),
      },
      spotCheckListener: e('ss_no_listener') == 'true' ? null : MySpotcheckListener());
  runApp(const MyApp());
}

// Android reads print() from logcat; on iOS the line also goes to the app's log file (ios AppDelegate).
void e2ePrint(String line) {
  print(line);
  const MethodChannel('spotcheck_e2e/extras').invokeMethod<void>('log', line).catchError((_) {});
}

class MySpotcheckListener extends SsSpotcheckListener {
  @override
  // Printed for the SpotCheck device tests, which read them from logcat (same lines as the Android example app).
  Future<void> onSurveyLoaded(Map<String, dynamic> response) async { e2ePrint("Loaded: $response"); }

  @override
  Future<void> onSurveyResponse(Map<String, dynamic> response) async { e2ePrint("Response: $response"); }

  @override
  Future<void> onCloseButtonTap() async { e2ePrint("User closed the SpotChecks"); }

  @override
  Future<void> onPartialSubmission(Map<String, dynamic> response) async { e2ePrint("Partial Submission: $response"); }
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    trackHome();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: SurveyScreen(),
      builder: (context, child) {
        return Scaffold(
          body: Stack(
            children: [
              child ?? const SizedBox(),
              spotCheck,
            ],
          ),
        );
      },
      navigatorObservers: [SsNavigationListener(spotCheck.spotCheckState)],
    );
  }
}

class SurveyScreen extends StatelessWidget {
  SurveyScreen({
    Key? key,
  }) : super(key: key);
  final domainController = TextEditingController();
  final tokenController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    trackHome();
    return Scaffold(
      appBar: AppBar(
        title: const Text("SurveySparrow"),
      ),
      body: Builder(
        builder: ((context) => Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const SpotCheckScreen(),
                          ),
                        );
                      },
                      child: const Text("SpotCheck"))
                ],
              ),
            )),
      ),
    );
  }
}
