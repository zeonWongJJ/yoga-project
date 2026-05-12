import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class DynamicsListPage extends StatefulWidget {
  const DynamicsListPage({super.key});

  @override
  State<DynamicsListPage> createState() => _DynamicsListPageState();
}

class _DynamicsListPageState extends State<DynamicsListPage> {
  List<dynamic> dynamics = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchDynamics();
  }

  Future<void> fetchDynamics() async {
    try {
      final res = await ApiService.get('/dynamics');
      final data = res['data'];
      setState(() {
        dynamics = data is Map<String, dynamic> ? (data['list'] ?? []) : (data ?? []);
        loading = false;
      });
    } catch (e) {
      debugPrint('Fetch dynamics failed: $e');
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('动态广场')),
      body: loading 
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            itemCount: dynamics.length,
            itemBuilder: (context, index) {
              final item = dynamics[index];
              return ListTile(
                title: Text(item['title'] ?? ''),
                subtitle: Text(item['content'] ?? ''),
              );
            },
          ),
    );
  }
}
