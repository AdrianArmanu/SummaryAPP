import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool) onThemeChanged;
  final String selectedLanguage;
  final Function(String) onLanguageChanged;
  final Map<String, Map<String, String>> translations;

  const SettingsScreen({
    Key? key,
    required this.isDarkMode,
    required this.onThemeChanged,
    required this.selectedLanguage,
    required this.onLanguageChanged,
    required this.translations,
  }) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  late bool _isDarkMode;
  late String _selectedLanguage;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.isDarkMode;
    _selectedLanguage = widget.selectedLanguage;

    // Inițializarea controller-ului pentru animație
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String translate(String key) {
    final map = {
      'română': {
        'settings': 'Setări',
        'darkMode': 'Mod Întunecat',
        'language': 'Limbă',
        'save': 'Salvează',
        'changes_saved': 'Modificările au fost salvate',
      },
      'русский': {
        'settings': 'Настройки',
        'darkMode': 'Темный режим',
        'language': 'Язык',
        'save': 'Сохранить',
        'changes_saved': 'Изменения сохранены',
      },
      'english': {
        'settings': 'Settings',
        'darkMode': 'Dark Mode',
        'language': 'Language',
        'save': 'Save',
        'changes_saved': 'Changes saved',
      },
    };

    return map[_selectedLanguage]?[key] ?? key;
  }

  void _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
    await prefs.setString('selectedLanguage', _selectedLanguage);
  }

  void _handleThemeChange(bool value) {
    setState(() {
      _isDarkMode = value;
    });

    // Rulează animația pentru feedback vizual
    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    widget.onThemeChanged(value);
    _savePreferences();

    // Afișează un feedback vizual temporar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(translate('changes_saved')),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _handleLanguageChange(String value) {
    setState(() {
      _selectedLanguage = value;
    });

    // Rulează animația pentru feedback vizual
    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    widget.onLanguageChanged(value);
    _savePreferences();

    // Afișează un feedback vizual temporar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(translate('changes_saved')),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(translate('settings')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Theme settings
            AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Card(
                  elevation: 2 + _animationController.value * 4,
                  color: Theme.of(context).cardColor.withOpacity(
                      1.0 - _animationController.value * 0.1),
                  child: child,
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      translate('darkMode'),
                      style: const TextStyle(fontSize: 16),
                    ),
                    Switch(
                      value: _isDarkMode,
                      onChanged: _handleThemeChange,
                      // Adăugăm animație suplimentară pentru switch
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Language settings
            AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Card(
                  elevation: 2 + _animationController.value * 4,
                  color: Theme.of(context).cardColor.withOpacity(
                      1.0 - _animationController.value * 0.1),
                  child: child,
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      translate('language'),
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 8),

                    // Language options with ripple effect
                    RadioListTile<String>(
                      title: const Text('Română'),
                      value: 'română',
                      groupValue: _selectedLanguage,
                      onChanged: (value) {
                        if (value != null) {
                          _handleLanguageChange(value);
                        }
                      },
                      activeColor: Theme.of(context).colorScheme.secondary,
                      // Adăugăm tranziție pentru selecție
                      toggleable: true,
                    ),
                    RadioListTile<String>(
                      title: const Text('Русский'),
                      value: 'русский',
                      groupValue: _selectedLanguage,
                      onChanged: (value) {
                        if (value != null) {
                          _handleLanguageChange(value);
                        }
                      },
                      activeColor: Theme.of(context).colorScheme.secondary,
                      toggleable: true,
                    ),
                    RadioListTile<String>(
                      title: const Text('English'),
                      value: 'english',
                      groupValue: _selectedLanguage,
                      onChanged: (value) {
                        if (value != null) {
                          _handleLanguageChange(value);
                        }
                      },
                      activeColor: Theme.of(context).colorScheme.secondary,
                      toggleable: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}