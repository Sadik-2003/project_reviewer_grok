import 'package:flutter/material.dart';
import 'screens/review_screen.dart';

void main() {
  runApp(const ProjectReviewerApp());
}

class ProjectReviewerApp extends StatelessWidget {
  const ProjectReviewerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Project Reviewer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0D0D1A),
      ),
      home: const ReviewScreen(),
    );
  }
}
