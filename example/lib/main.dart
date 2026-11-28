import 'package:flutter/material.dart';
import 'package:flutter_squircle_grid/flutter_squircle_grid.dart';

void main() => runApp(const DashboardApp());

class DashboardApp extends StatelessWidget {
  const DashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Studio Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF354F36)),
        scaffoldBackgroundColor: const Color(0xFFF7F4ED),
      ),
      home: const Dashboard(),
    );
  }
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  static const _metrics = <String, _Metric>{
    'projects': _Metric(
      'Active projects',
      '08',
      Icons.layers_outlined,
      0xFFE0E8C9,
    ),
    'tasks': _Metric('Tasks complete', '24', Icons.task_alt, 0xFFF2DBB6),
    'hours': _Metric('Focus hours', '16.5', Icons.schedule, 0xFFD8E8DE),
    'notes': _Metric('Design notes', '12', Icons.edit_note, 0xFFF1DCD5),
    'reviews': _Metric(
      'In review',
      '03',
      Icons.rate_review_outlined,
      0xFFE6E1F0,
    ),
    'milestones': _Metric('Milestones', '05', Icons.flag_outlined, 0xFFECE3CC),
  };

  final _store = SquircleGridPreferences(key: 'studio_dashboard_layout');
  late SquircleGridLayout _layout = SquircleGridLayout(_metrics.keys);
  Future<void> _writes = Future<void>.value();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    String? message;
    SquircleGridLayout? restored;
    try {
      restored = (await _store.load())?.reconcile(_metrics.keys);
    } on FormatException {
      message =
          'The saved layout could not be read. Showing the default order.';
    } catch (_) {
      message = 'The saved layout could not be loaded.';
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (restored != null) _layout = restored;
    });
    if (message != null) _showMessage(message);
  }

  void _applyLayout(SquircleGridLayout layout, {bool reset = false}) {
    setState(() => _layout = layout);

    // Preserve write order if someone reorders again before the save completes.
    _writes = _writes.then((_) async {
      try {
        if (reset) {
          await _store.clear();
        } else {
          await _store.save(layout);
        }
      } catch (_) {
        if (mounted) _showMessage('The layout could not be saved.');
      }
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.space_dashboard_outlined,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Studio Dashboard',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _loading
                              ? null
                              : () => _applyLayout(
                                  SquircleGridLayout(_metrics.keys),
                                  reset: true,
                                ),
                          icon: const Icon(Icons.restart_alt),
                          label: const Text('Reset'),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'Studio overview',
                    style: TextStyle(
                      fontSize: 36,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Press and hold a card to rearrange it.'),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : SquircleGrid(
                            items: [
                              for (final id in _layout.itemIds)
                                SquircleGridItem(
                                  id: id,
                                  child: _MetricContent(metric: _metrics[id]!),
                                ),
                            ],
                            onReorder: _applyLayout,
                            minTileWidth: 224,
                            maxColumns: 3,
                            tileHeight: 152,
                            spacing: 16,
                            padding: const EdgeInsets.only(bottom: 20),
                            cardBuilder: (context, item) => SquircleCard(
                              color: Color(_metrics[item.id]!.color),
                              padding: const EdgeInsets.all(16),
                              child: item.child,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric {
  const _Metric(this.label, this.value, this.icon, this.color);

  final String label;
  final String value;
  final IconData icon;
  final int color;
}

class _MetricContent extends StatelessWidget {
  const _MetricContent({required this.metric});

  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(metric.icon, size: 20),
            const Spacer(),
            const Icon(Icons.drag_indicator, size: 20, color: Colors.black54),
          ],
        ),
        const Spacer(),
        Text(
          metric.value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 34,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 4),
        Text(metric.label),
      ],
    );
  }
}
