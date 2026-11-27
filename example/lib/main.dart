import 'package:flutter/foundation.dart';
import 'package:flutter_smart_responsive_check/flutter_smart_responsive_check.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const ResponsiveCheckExampleApp());
}

class ResponsiveCheckExampleApp extends StatelessWidget {
  const ResponsiveCheckExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Responsive Check',
      debugShowCheckedModeBanner: false,
      builder: SmartResponsiveHost.materialBuilder(
        config: SmartResponsiveConfig(
          enabled: kDebugMode,
          showFab: true,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomeScreen(),
        '/bad-fixed': (_) => const BadFixedWidthScreen(),
        '/bad-overflow': (_) => const BadOverflowScreen(),
        '/good-media': (_) => const GoodMediaQueryScreen(),
        '/good-layout': (_) => const GoodLayoutBuilderScreen(),
      },
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Responsive Check')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Open a screen, then tap the FAB to see runtime findings. '
            'Run the CLI on lib/ for static file:line hits.',
          ),
          const SizedBox(height: 16),
          _nav(context, 'Bad — fixed 400px width', '/bad-fixed'),
          _nav(context, 'Bad — horizontal overflow', '/bad-overflow'),
          _nav(context, 'Good — MediaQuery', '/good-media'),
          _nav(context, 'Good — LayoutBuilder', '/good-layout'),
        ],
      ),
    );
  }

  Widget _nav(BuildContext context, String label, String route) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FilledButton(
        onPressed: () => Navigator.pushNamed(context, route),
        child: Text(label),
      ),
    );
  }
}

/// Intentionally bad: fixed width without MediaQuery.
class BadFixedWidthScreen extends StatelessWidget {
  const BadFixedWidthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fixed width')),
      body: Center(
        child: Container(
          width: 400,
          height: 120,
          color: Colors.orange.shade200,
          alignment: Alignment.center,
          child: const Text('width: 400 — not responsive'),
        ),
      ),
    );
  }
}

/// Intentionally bad: row that overflows on narrow screens.
class BadOverflowScreen extends StatelessWidget {
  const BadOverflowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Overflow')),
      body: const SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: Row(
          children: [
            SizedBox(
              width: 280,
              child: Text(
                'AAAAAAAAAA BBBBBBBBBB CCCCCCCCCC ',
                softWrap: false,
                overflow: TextOverflow.visible,
              ),
            ),
            SizedBox(
              width: 280,
              child: Text(
                'DDDDDDDDDD EEEEEEEEEE FFFFFFFFFF ',
                softWrap: false,
                overflow: TextOverflow.visible,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Good: sizes from MediaQuery.
class GoodMediaQueryScreen extends StatelessWidget {
  const GoodMediaQueryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width * 0.8;
    return Scaffold(
      appBar: AppBar(title: const Text('MediaQuery')),
      body: Center(
        child: Container(
          width: width,
          height: 120,
          color: Colors.green.shade200,
          alignment: Alignment.center,
          child: Text('80% of ${MediaQuery.sizeOf(context).width.toInt()}'),
        ),
      ),
    );
  }
}

/// Good: LayoutBuilder constraints.
class GoodLayoutBuilderScreen extends StatelessWidget {
  const GoodLayoutBuilderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LayoutBuilder')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Center(
            child: Container(
              width: constraints.maxWidth * 0.7,
              height: 120,
              color: Colors.teal.shade200,
              alignment: Alignment.center,
              child: Text(
                '70% of ${constraints.maxWidth.toInt()}',
              ),
            ),
          );
        },
      ),
    );
  }
}
