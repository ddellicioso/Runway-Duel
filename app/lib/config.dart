/// Where the FastAPI server runs.
///
/// Change it when you start the app, no code edit needed:
///   flutter run --dart-define=API_BASE=http://192.168.1.20:8000
///
/// * Android emulator: http://10.0.2.2:8000 (= your computer's localhost)
/// * iOS simulator:    http://localhost:8000
/// * Real phone:       http://<your computer's Wi-Fi IP>:8000 (same Wi-Fi!)
const String apiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'http://10.0.2.2:8000',
);

/// Shows "Demo: end duel now" buttons for the market presentation.
///   flutter run --dart-define=DEMO_CONTROLS=true
/// (the server must also run with DEMO_MODE=1)
const bool demoControls = bool.fromEnvironment('DEMO_CONTROLS');

/// How often live screens ask the server for new votes.
const Duration livePollInterval = Duration(seconds: 4);
