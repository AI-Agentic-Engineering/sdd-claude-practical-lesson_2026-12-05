import 'package:flutter/material.dart';

/// Root widget: the single Material 3 theme and the home screen.
class App extends StatelessWidget {
  const App({super.key});

  static const title = 'Medicine level tracker';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: title,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const HomeScreen(),
    );
  }
}

/// Placeholder home screen; the first feature replaces its body.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(App.title)),
      body: const Center(child: Text('No medicines yet')),
    );
  }
}
