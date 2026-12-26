import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/home_page.dart';
import 'package:monthie/storage/event_storage.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final directory = await getApplicationSupportDirectory();
  runApp(
    MyApp(eventStorage: EventStorage(path: '${directory.path}/storage.db')),
  );
}

class const MyApp({super.key, required this.eventStorage})
    extends StatelessWidget {
  final EventStorage eventStorage;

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
      home: MyHomePage(title: 'Calendar', eventStorage: eventStorage),
    );
  }
}
