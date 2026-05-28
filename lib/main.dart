import 'package:flutter/material.dart';
import 'services/diary_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final diaryService = DiaryService();
  await diaryService.init();
  runApp(RamApp(diaryService: diaryService));
}

class RamApp extends StatelessWidget {
  final DiaryService diaryService;

  const RamApp({super.key, required this.diaryService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RAM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2C2C2C),
          brightness: Brightness.light,
        ),
        fontFamily: '.AppleSystemUIFont',
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
      ),
      home: HomeScreen(diaryService: diaryService),
    );
  }
}
