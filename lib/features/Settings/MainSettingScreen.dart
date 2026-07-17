import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/features/Settings/components/SettingsGridComponent.dart';
import 'package:flutter/material.dart';

class Mainsettingscreen extends StatelessWidget {
  const Mainsettingscreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(vertical: FigmaSize.h(18), horizontal: FigmaSize.w(20)),
        child: const SettingsIconGrid(),
      ),
    );
  }
}