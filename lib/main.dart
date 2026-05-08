import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Control Tanque IoT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: const TanqueMonitor(),
    );
  }
}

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
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        title: const Text('Monitoreo HMI - Tanque', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blueAccent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const LogHistoricoScreen()));
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // PANEL LCD SIMULADO
              _buildLCDPanel(),
              const SizedBox(height: 40),
              
              // SECCIÓN DEL TANQUE
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Válvula / Bomba indicadora visual
                  _buildPumpIndicator(),
                  const SizedBox(width: 20),
                  // Contenedor del Tanque animado
                  _buildTank(),
                ],
              ),
              const SizedBox(height: 40),
              
              // TARJETAS DE DATOS EXTRA
              _buildDataCards(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLCDPanel() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 400),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
      decoration: BoxDecoration(
        color: const Color(0xFF87AD4F), // Color verde típico de un LCD 16x2
        border: Border.all(color: const Color(0xFF333333), width: 6),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Nivel: ${_porcentaje.toStringAsFixed(0)}%",
            style: const TextStyle(
              fontFamily: 'Courier', // Monospace para parecer un LCD
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111111),
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _bombaActiva ? "BOMBA: ON " : "BOMBA: OFF",
            style: const TextStyle(
              fontFamily: 'Courier',
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111111),
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTank() {
    const double tankHeight = 300.0;
    const double tankWidth = 160.0;

    return Column(
      children: [
        const Text("Tanque Principal", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black54)),
        const SizedBox(height: 10),
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            // Estructura del tanque (contenedor vacío)
            Container(
              height: tankHeight,
              width: tankWidth,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.blueGrey, width: 4),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(5, 5))
                ],
              ),
            ),
            // Agua (Animada)
            AnimatedContainer(
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeInOut,
              height: tankHeight * (_porcentaje / 100).clamp(0.0, 1.0),
              width: tankWidth - 8, // Ajuste por el borde
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.7),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
            ),
            // Línea de Margen 90%
            Positioned(
              bottom: tankHeight * 0.9,
              left: 0,
              right: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 2, color: Colors.red),
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text("90%", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                  )
                ],
              ),
            ),
            // Línea de Margen 30%
            Positioned(
              bottom: tankHeight * 0.3,
              left: 0,
              right: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 2, color: Colors.orange),
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text("30%", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                  )
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPumpIndicator() {
    return Column(
      children: [
        const Text("Válvula / Bomba", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black54)),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _bombaActiva ? Colors.green : Colors.grey.shade400,
            boxShadow: [
              if (_bombaActiva)
                BoxShadow(color: Colors.green.withOpacity(0.6), blurRadius: 15, spreadRadius: 5)
            ],
          ),
          child: Icon(
            _bombaActiva ? Icons.water_drop : Icons.water_drop_outlined,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _bombaActiva ? "ACTIVA" : "INACTIVA",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _bombaActiva ? Colors.green : Colors.grey,
          ),
        )
      ],
    );
  }

  Widget _buildDataCards() {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      children: [
        _infoCard("Sensor Distancia", "${_distancia.toStringAsFixed(1)} cm", Icons.straighten, Colors.purple),
        _infoCard("Última Actualización", _timestamp, Icons.access_time, Colors.orange),
      ],
    );
  }

  Widget _infoCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, 3))],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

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
        title: const Text('Log Histórico', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.blueAccent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder(
        stream: _dbRef.orderByKey().limitToLast(50).onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return const Center(child: Text('No hay registros históricos.'));
          }

          final data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          final List<Map<dynamic, dynamic>> logs = [];
          data.forEach((key, value) {
            final log = Map<dynamic, dynamic>.from(value as Map);
            log['key'] = key;
            logs.add(log);
          });
          
          // Ordenar del más reciente al más antiguo (asumiendo que keys son cronológicos, Firebase push keys lo son)
          logs.sort((a, b) => b['key'].compareTo(a['key']));

          return ListView.builder(
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              final porcentaje = log['porcentaje'] ?? 0;
              final bomba = log['bomba'] ?? false;
              final timestamp = log['timestamp'] ?? '--:--:--';
              
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: Icon(
                    bomba ? Icons.water_drop : Icons.water_drop_outlined,
                    color: bomba ? Colors.green : Colors.grey,
                  ),
                  title: Text('Nivel: $porcentaje%'),
                  subtitle: Text('Bomba: ${bomba ? "ON" : "OFF"}'),
                  trailing: Text(timestamp.toString()),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
