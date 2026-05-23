import 'package:flutter/material.dart';

void main() {
  runApp(const AutoSoutiApp());
}

class AutoSoutiApp extends StatelessWidget {
  const AutoSoutiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '录屏搜题',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('录屏搜题'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.screen_search_desktop_outlined,
              size: 100,
              color: Colors.blue,
            ),
            SizedBox(height: 20),
            Text(
              '录屏搜题 App',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              '导入题库，录屏自动识别题目',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: Start screen recording
        },
        icon: const Icon(Icons.fiber_manual_record),
        label: const Text('开始录屏'),
      ),
    );
  }
}
