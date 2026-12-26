import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monthie',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useSystemColors: true),
      darkTheme: ThemeData(
        colorScheme: .fromSeed(
          seedColor: const .fromARGB(255, 18, 75, 206),
          brightness: .dark,
        ),
      ),
      themeMode: .dark,
      home: const MyHomePage(title: 'Calendar'),
    );
  }
}
