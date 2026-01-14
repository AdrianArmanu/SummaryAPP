import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  final Map<String, Map<String, String>> translations;
  final String selectedLanguage;
  final bool isDarkMode;

  const AboutScreen({
    Key? key,
    required this.translations,
    required this.selectedLanguage,
    required this.isDarkMode,
  }) : super(key: key);

  String translate(String key) {
    final map = {
      'română': {
        'about': 'Despre',
        'version': 'Versiune',
        'description': 'SummarAI ajută utilizatorii să transforme texte lungi în rezumate clare și inteligente în limba română, engleză și rusă.',
        'features': 'Caracteristici',
        'offlineMode': 'Mod offline pentru procesarea textelor fără conexiune la internet',
        'aiMode': 'Mod AI online pentru procesare avansată și suport pentru fișiere multiple',
        'multiLanguage': 'Suport pentru mai multe limbi',
        'adjustable': 'Rezumate ajustabile în funcție de lungime',
        'developed': 'Dezvoltat de',
        'copyright': 'Toate drepturile rezervate',
      },
      'русский': {
        'about': 'О приложении',
        'version': 'Версия',
        'description': 'SummarAI помогает пользователям превращать длинные тексты в четкие и умные резюме на румынском, английском и русском языках.',
        'features': 'Особенности',
        'offlineMode': 'Оффлайн-режим для обработки текста без подключения к Интернету',
        'aiMode': 'Онлайн-режим ИИ для расширенной обработки и поддержки нескольких файлов',
        'multiLanguage': 'Поддержка нескольких языков',
        'adjustable': 'Настраиваемые по длине сводки',
        'developed': 'Разработано',
        'copyright': 'Все права защищены',
      },
      'english': {
        'about': 'About',
        'version': 'Version',
        'description': 'SummarAI helps users transform long texts into clear and intelligent summaries in Romanian, English, and Russian.',
        'features': 'Features',
        'offlineMode': 'Offline mode for text processing without internet connection',
        'aiMode': 'Online AI mode for advanced processing and multiple file support',
        'multiLanguage': 'Support for multiple languages',
        'adjustable': 'Adjustable length summaries',
        'developed': 'Developed by',
        'copyright': 'All rights reserved',
      },
    };

    return map[selectedLanguage]?[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(translate('about')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App logo and name
            Center(
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: isDarkMode ? Colors.blueGrey[800] : Colors.indigo,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.auto_awesome,
                        size: 50,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'SummarAI',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${translate('version')}: 1.0.3',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDarkMode ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // App description
            Text(
              translate('description'),
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 32),

            // Features
            Text(
              translate('features'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            FeatureItem(
              icon: Icons.offline_bolt,
              text: translate('offlineMode'),
              isDarkMode: isDarkMode,
            ),
            FeatureItem(
              icon: Icons.cloud,
              text: translate('aiMode'),
              isDarkMode: isDarkMode,
            ),
            FeatureItem(
              icon: Icons.language,
              text: translate('multiLanguage'),
              isDarkMode: isDarkMode,
            ),
            FeatureItem(
              icon: Icons.compress,
              text: translate('adjustable'),
              isDarkMode: isDarkMode,
            ),

            const SizedBox(height: 32),

            // Developer info
            Center(
              child: Column(
                children: [
                  Text(
                    '${translate('developed')} SummarAI Team',
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '© 2025 SummarAI. ${translate('copyright')}.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeatureItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isDarkMode;

  const FeatureItem({
    Key? key,
    required this.icon,
    required this.text,
    required this.isDarkMode,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.blueGrey[800] : Colors.indigo[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: isDarkMode ? Colors.white : Colors.indigo,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}