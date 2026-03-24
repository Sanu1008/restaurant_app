// lib/main.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'config.dart';
import 'api_service.dart';
import 'models.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Restaurant App',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      home: const CheckAuth(), // 1. Check if user is logged in
    );
  }
}

// --- SCREEN 1: CHECK AUTH ---
class CheckAuth extends StatelessWidget {
  const CheckAuth({super.key});

  Future<String?> _getUser() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('username');
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _getUser(),
      builder: (context, snapshot) {
        // While loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // After loading
        if (snapshot.data != null) {
          return FloorPlanScreen(username: snapshot.data!);
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}

// --- SCREEN 2: LOGIN ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _isLoading = false;

  void _login() async {
    setState(() => _isLoading = true);
    bool success = await ApiService().login(_userController.text, _passController.text);
    
    if (success) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      prefs.setString('username', _userController.text);
      // ignore: use_build_context_synchronously
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FloorPlanScreen(username: _userController.text)));
    } else {
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login Failed')));
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.restaurant, size: 60, color: Colors.indigo),
              const SizedBox(height: 20),
              TextField(controller: _userController, decoration: const InputDecoration(labelText: 'Username')),
              TextField(controller: _passController, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
              const SizedBox(height: 30),
              _isLoading 
                ? const CircularProgressIndicator()
                : ElevatedButton(onPressed: _login, child: const Text('LOGIN')),
            ],
          ),
        ),
      ),
    );
  }
}

// --- SCREEN 3: FLOOR PLAN (Main) ---
class FloorPlanScreen extends StatefulWidget {
  final String username;
  const FloorPlanScreen({super.key, required this.username});

  @override
  State<FloorPlanScreen> createState() => _FloorPlanScreenState();
}

class _FloorPlanScreenState extends State<FloorPlanScreen> {
  List<TableModel> tables = [];
  bool isLoading = true;
  late WebSocketChannel channel;

  @override
  void initState() {
    super.initState();
    loadTables();
    connectWebSocket();
  }

  void connectWebSocket() {
    channel = WebSocketChannel.connect(Uri.parse(Config.wsUrl));
    channel.stream.listen((event) {
      // If server sends any update, refresh the list
      print("WebSocket Update Received");
      loadTables();
    });
  }

  Future<void> loadTables() async {
    try {
      var data = await ApiService().fetchTables();
      setState(() {
        tables = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    channel.sink.close(); // Close websocket when leaving
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Floor Plan"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadTables,
          )
        ],
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // 2 columns
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.8,
            ),
            itemCount: tables.length,
            itemBuilder: (context, index) {
              final table = tables[index];
              return TableCard(
                table: table, 
                username: widget.username,
                onAddGroup: loadTables, // Callback to refresh
              );
            },
          ),
    );
  }
}

// --- WIDGET: TABLE CARD ---
class TableCard extends StatelessWidget {
  final TableModel table;
  final String username;
  final VoidCallback onAddGroup;

  const TableCard({
    super.key, 
    required this.table, 
    required this.username, 
    required this.onAddGroup,
  });

  void _showAddGroupDialog(BuildContext context) {
    int guestCount = 2;
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Add Group to Table ${table.number}'),
          content: TextField(
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Number of Guests'),
            onChanged: (val) => guestCount = int.tryParse(val) ?? 1,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await ApiService().addGuestGroup(table.id, guestCount, username);
                // ignore: use_build_context_synchronously
                Navigator.pop(ctx);
                onAddGroup(); // Refresh the grid
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      color: table.isOccupied ? Colors.green[50] : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: table.isOccupied ? Colors.green : Colors.grey.shade300, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "T${table.number}",
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Icon(
                  table.isOccupied ? Icons.people : Icons.event_available,
                  color: table.isOccupied ? Colors.green : Colors.grey,
                )
              ],
            ),
            const Divider(),
            // List of Groups
            Expanded(
              child: table.isOccupied
                  ? ListView.builder(
                      itemCount: table.guestGroups.length,
                      itemBuilder: (ctx, i) {
                        final g = table.guestGroups[i];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.group),
                          title: Text("Group #${g.id}"),
                          subtitle: Text("${g.guestCount} Guests"),
                        );
                      },
                    )
                  : const Center(child: Text("Vacant", style: TextStyle(color: Colors.grey))),
            ),
            // Add Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text("Add Group"),
                onPressed: () => _showAddGroupDialog(context),
              ),
            )
          ],
        ),
      ),
    );
  }
}