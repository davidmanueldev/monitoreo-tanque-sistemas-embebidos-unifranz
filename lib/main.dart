import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wave/wave.dart';
import 'package:wave/config.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

// --- DOODLE THEME ---
class DoodleTheme {
  static const Color primary = Color(0xFF49B6E5);
  static const Color secondary = Color(0xFF263D5B);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF111827);
  static const Color neutral = Color(0xFFE5E7EB);

  static ThemeData get themeData {
    return ThemeData(
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: danger,
        onPrimary: surface,
        onSecondary: surface,
        onSurface: text,
        onError: surface,
      ),
      scaffoldBackgroundColor: surface,
      textTheme: TextTheme(
        displayLarge: GoogleFonts.deliusSwashCaps(fontSize: 40, color: text, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.deliusSwashCaps(fontSize: 32, color: text, fontWeight: FontWeight.bold),
        titleMedium: GoogleFonts.deliusSwashCaps(fontSize: 24, color: text, fontWeight: FontWeight.bold),
        bodyLarge: GoogleFonts.deliusSwashCaps(fontSize: 18, color: text),
        bodyMedium: GoogleFonts.deliusSwashCaps(fontSize: 16, color: text),
        labelLarge: GoogleFonts.jetBrainsMono(fontSize: 14, color: text, fontWeight: FontWeight.bold),
        labelMedium: GoogleFonts.jetBrainsMono(fontSize: 12, color: text),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: text),
        centerTitle: true,
        titleTextStyle: GoogleFonts.deliusSwashCaps(fontSize: 24, color: text, fontWeight: FontWeight.bold),
      ),
      useMaterial3: true,
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Control Tanque IoT',
      debugShowCheckedModeBanner: false,
      theme: DoodleTheme.themeData,
      home: const SplashScreen(),
    );
  }
}

// --- SPLASH SCREEN ---
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _scaleAnimation = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 800),
          pageBuilder: (context, animation, secondaryAnimation) => const TanqueMonitor(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DoodleTheme.surface,
      body: Stack(
        children: [
          // Background Waves
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 200,
              child: WaveWidget(
                config: CustomConfig(
                  colors: [
                    DoodleTheme.primary.withValues(alpha: 0.4),
                    DoodleTheme.primary.withValues(alpha: 0.7),
                    DoodleTheme.primary,
                  ],
                  durations: [35000, 19440, 10800],
                  heightPercentages: [0.20, 0.23, 0.25],
                ),
                backgroundColor: Colors.transparent,
                size: const Size(double.infinity, double.infinity),
                waveAmplitude: 0,
              ),
            ),
          ),
          // Content
          Center(
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: FadeTransition(
                opacity: _opacityAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: DoodleTheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: DoodleTheme.text, width: 3),
                        boxShadow: const [
                          BoxShadow(color: DoodleTheme.text, offset: Offset(4, 4)),
                        ],
                      ),
                      child: const Icon(Icons.water_drop, size: 80, color: DoodleTheme.primary),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Smart\nTank',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.deliusSwashCaps(
                        fontSize: 48,
                        color: DoodleTheme.text,
                        fontWeight: FontWeight.bold,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- MAIN MONITOR SCREEN ---
class TanqueMonitor extends StatefulWidget {
  const TanqueMonitor({super.key});

  @override
  State<TanqueMonitor> createState() => _TanqueMonitorState();
}

class _TanqueMonitorState extends State<TanqueMonitor> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref('/Tanque/EstadoActual');
  
  double _porcentaje = 0;
  bool _bombaActiva = false;
  double _distancia = 0;
  String _timestamp = "--:--:--";

  @override
  void initState() {
    super.initState();
    _escucharBaseDeDatos();
  }

  void _escucharBaseDeDatos() {
    _dbRef.onValue.listen((DatabaseEvent event) {
      final data = event.snapshot.value;
      if (data != null && data is Map) {
        setState(() {
          _porcentaje = (data['porcentaje'] ?? 0).toDouble();
          _bombaActiva = data['bomba'] ?? false;
          _distancia = (data['distancia'] ?? 0).toDouble();
          _timestamp = data['timestamp'] ?? "--:--:--";
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tank Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu, size: 28),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const LogHistoricoScreen()));
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildDoodleLCD(),
              const SizedBox(height: 32),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildDoodlePump(),
                    const SizedBox(width: 32),
                    _buildDoodleTank(),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              _buildDataCards(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoodleLCD() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
      decoration: BoxDecoration(
        color: DoodleTheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DoodleTheme.text, width: 3),
        boxShadow: const [
          BoxShadow(color: DoodleTheme.text, offset: Offset(6, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Nivel de Agua",
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            "${_porcentaje.toStringAsFixed(1)} %",
            style: GoogleFonts.jetBrainsMono(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: DoodleTheme.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoodleTank() {
    const double tankHeight = 280.0;
    const double tankWidth = 140.0;
    
    // Ensure value is between 0 and 1
    final double fillRatio = (_porcentaje / 100).clamp(0.0, 1.0);

    return Column(
      children: [
        Text(
          "TANQUE",
          style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Container(
          height: tankHeight,
          width: tankWidth,
          decoration: BoxDecoration(
            color: DoodleTheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: DoodleTheme.text, width: 4),
            boxShadow: const [
              BoxShadow(color: DoodleTheme.text, offset: Offset(8, 8)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // Waves filling the tank
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  height: tankHeight * fillRatio,
                  width: double.infinity,
                  child: WaveWidget(
                    config: CustomConfig(
                      colors: [
                        DoodleTheme.primary.withValues(alpha: 0.5),
                        DoodleTheme.primary.withValues(alpha: 0.8),
                        DoodleTheme.primary,
                      ],
                      durations: [15000, 10000, 5000],
                      heightPercentages: [0.05, 0.08, 0.1],
                    ),
                    backgroundColor: Colors.transparent,
                    size: const Size(double.infinity, double.infinity),
                    waveAmplitude: 0,
                  ),
                ),
                // Warning/Success Lines drawn like markers
                Positioned(
                  bottom: tankHeight * 0.9,
                  left: 0, right: 0,
                  child: _buildMarkerLine("90% MAX", DoodleTheme.success),
                ),
                Positioned(
                  bottom: tankHeight * 0.3,
                  left: 0, right: 0,
                  child: _buildMarkerLine("30% MIN", DoodleTheme.warning),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMarkerLine(String label, Color color) {
    return Row(
      children: [
        Container(width: 8, height: 3, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.jetBrainsMono(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildDoodlePump() {
    return Column(
      children: [
        Text(
          "BOMBA",
          style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: _bombaActiva ? DoodleTheme.success : DoodleTheme.surface,
            shape: BoxShape.circle,
            border: Border.all(color: DoodleTheme.text, width: 3),
            boxShadow: const [
              BoxShadow(color: DoodleTheme.text, offset: Offset(4, 4)),
            ],
          ),
          child: Icon(
            _bombaActiva ? Icons.power : Icons.power_off,
            color: _bombaActiva ? DoodleTheme.surface : DoodleTheme.text,
            size: 40,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: _bombaActiva ? DoodleTheme.success : DoodleTheme.danger,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: DoodleTheme.text, width: 2),
          ),
          child: Text(
            _bombaActiva ? "ON" : "OFF",
            style: GoogleFonts.jetBrainsMono(
              fontWeight: FontWeight.bold,
              color: DoodleTheme.surface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDataCards() {
    return Row(
      children: [
        Expanded(
          child: _doodleCard(
            "Distancia",
            "${_distancia.toStringAsFixed(1)} cm",
            Icons.straighten,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _doodleCard(
            "Hora",
            _timestamp,
            Icons.schedule,
          ),
        ),
      ],
    );
  }

  Widget _doodleCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DoodleTheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DoodleTheme.text, width: 2.5),
        boxShadow: const [
          BoxShadow(color: DoodleTheme.text, offset: Offset(4, 4)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: DoodleTheme.secondary),
          const SizedBox(height: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: DoodleTheme.text,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// --- LOG HISTORICO SCREEN ---
class LogHistoricoScreen extends StatefulWidget {
  const LogHistoricoScreen({super.key});

  @override
  State<LogHistoricoScreen> createState() => _LogHistoricoScreenState();
}

class _LogHistoricoScreenState extends State<LogHistoricoScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref('/Tanque/LogHistorico');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Histórico'),
      ),
      body: StreamBuilder(
        stream: _dbRef.orderByKey().limitToLast(50).onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: DoodleTheme.primary,
                strokeWidth: 4,
              ),
            );
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: Theme.of(context).textTheme.bodyLarge));
          }
          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return Center(
              child: Text(
                'No hay registros',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: DoodleTheme.secondary),
              ),
            );
          }

          final data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          final List<Map<dynamic, dynamic>> logs = [];
          data.forEach((key, value) {
            final log = Map<dynamic, dynamic>.from(value as Map);
            log['key'] = key;
            logs.add(log);
          });
          
          // Ordenar del más reciente al más antiguo
          logs.sort((a, b) => b['key'].compareTo(a['key']));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              final porcentaje = log['porcentaje'] ?? 0;
              final bomba = log['bomba'] ?? false;
              final timestamp = log['timestamp'] ?? '--:--:--';
              
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: DoodleTheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: DoodleTheme.text, width: 2),
                  boxShadow: const [
                    BoxShadow(color: DoodleTheme.text, offset: Offset(4, 4)),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: bomba ? DoodleTheme.success : DoodleTheme.danger,
                      shape: BoxShape.circle,
                      border: Border.all(color: DoodleTheme.text, width: 2),
                    ),
                    child: Icon(
                      bomba ? Icons.water_drop : Icons.water_drop_outlined,
                      color: DoodleTheme.surface,
                    ),
                  ),
                  title: Text(
                    'Nivel: ${porcentaje.toStringAsFixed(1)}%',
                    style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Text(
                    'Bomba: ${bomba ? "ON" : "OFF"}',
                    style: GoogleFonts.deliusSwashCaps(fontSize: 16),
                  ),
                  trailing: Text(
                    timestamp.toString(),
                    style: GoogleFonts.jetBrainsMono(
                      color: DoodleTheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
