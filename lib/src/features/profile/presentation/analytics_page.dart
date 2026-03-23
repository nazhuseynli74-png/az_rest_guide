import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../models/analytics_event.dart';

class AnalyticsPage extends ConsumerStatefulWidget {
  const AnalyticsPage({super.key});

  @override
  ConsumerState<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends ConsumerState<AnalyticsPage> {
  List<AnalyticsEvent> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadEvents();
    });
  }

  Future<void> _loadEvents() async {
    final events = await ref.read(analyticsStoreProvider).load();
    if (!mounted) return;
    setState(() {
      _events = events;
      _isLoading = false;
    });
  }

  Future<void> _clearEvents() async {
    await ref.read(analyticsStoreProvider).clear();
    await _loadEvents();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('İstifadəçi logları'),
        actions: [
          IconButton(
            onPressed: _events.isEmpty ? null : _clearEvents,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Bütün logları sil',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _events.isEmpty
              ? const Center(child: Text('Hələ heç bir fəaliyyət qeydə alınmayıb.'))
              : ListView.builder(
                  itemCount: _events.length,
                  itemBuilder: (context, index) {
                    final event = _events[index];
                    return ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(event.type),
                      subtitle: Text(event.detail),
                      trailing: Text(
                        '${event.createdAt.toLocal()}'.split('.').first,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    );
                  },
                ),
    );
  }
}
