import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:summarai/services/offline_summarization.dart';
import 'package:summarai/services/online_summarization.dart';
import 'package:summarai/Interface/history_screen.dart';
import 'package:summarai/Interface/settings_screen.dart';
import 'package:summarai/Interface/about_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:summarai/services/history_service.dart';

class Interface extends StatefulWidget {
  const Interface({Key? key}) : super(key: key);

  @override
  _InterfaceState createState() => _InterfaceState();
}

class _InterfaceState extends State<Interface> {
  bool isOnline = false;
  double summaryPercentage = 50.0;
  String selectedLanguage = 'română';
  String originalText = '';
  String summarizedText = '';
  bool isProcessing = false;
  bool isDarkMode = false;
  final TextEditingController _textController = TextEditingController();
  final HistoryService _historyService = HistoryService();

  final Map<String, Map<String, String>> translations = {
    'română': {
      'appTitle': 'SummarAI',
      'offline': 'Offline',
      'online': 'AI Online',
      'textOriginal': 'Text Original',
      'introduceText': 'Introduceți sau lipiți textul aici...',
      'sumarizeaza': 'Sumarizează',
      'rezumat': 'Rezumat',
      'acasa': 'Acasă',
      'schimbaLimba': 'Schimbă Limba',
      'istoric': 'Istoric',
      'setari': 'Setări',
      'despre': 'Despre',
      'fileLoadError': 'Eroare la încărcarea fișierului',
      'cannotProcess': 'Nu se poate procesa fișierul în modul offline',
      'fileLoaded': 'Fișier încărcat',
      'copySuccess': 'Copiat în clipboard',
    },
    'русский': {
      'appTitle': 'SummarAI',
      'offline': 'Оффлайн',
      'online': 'AI Онлайн',
      'textOriginal': 'Исходный текст',
      'introduceText': 'Введите или вставьте текст здесь...',
      'sumarizeaza': 'Обобщить',
      'rezumat': 'Сводка',
      'acasa': 'Главная',
      'schimbaLimba': 'Изменить язык',
      'istoric': 'История',
      'setari': 'Настройки',
      'despre': 'О приложении',
      'fileLoadError': 'Ошибка загрузки файла',
      'cannotProcess': 'Невозможно обработать файл в автономном режиме',
      'fileLoaded': 'Файл загружен',
      'copySuccess': 'Скопировано в буфер обмена',
    },
    'english': {
      'appTitle': 'SummarAI',
      'offline': 'Offline',
      'online': 'AI Online',
      'textOriginal': 'Original Text',
      'introduceText': 'Enter or paste your text here...',
      'sumarizeaza': 'Summarize',
      'rezumat': 'Summary',
      'acasa': 'Home',
      'schimbaLimba': 'Change Language',
      'istoric': 'History',
      'setari': 'Settings',
      'despre': 'About',
      'fileLoadError': 'Error loading file',
      'cannotProcess': 'Cannot process file in offline mode',
      'fileLoaded': 'File loaded',
      'copySuccess': 'Copied to clipboard',
    },
  };

  @override
  void initState() {
    super.initState();
    _textController.text = originalText;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isDarkMode = prefs.getBool('isDarkMode') ?? false;
      selectedLanguage = prefs.getString('language') ?? 'română';
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  String translate(String key) {
    return translations[selectedLanguage]?[key] ?? key;
  }

  void changeLanguage(String language) {
    setState(() {
      selectedLanguage = language;
    });
    _saveLanguagePreference(language);
    Navigator.pop(context);
  }

  Future<void> _saveLanguagePreference(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', language);
  }

  Future<void> pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'docx', 'mp3', 'mp4'],
      );

      if (result != null && result.files.single.path != null) {
        File file = File(result.files.single.path!);

        if (result.files.single.extension == 'txt') {
          // Read text file directly
          String fileContent = await file.readAsString();
          setState(() {
            originalText = fileContent;
            _textController.text = fileContent;
          });
        } else if (isOnline) {
          // Pentru fișiere non-txt, procesează-le prin API când suntem online
          final fileBytes = await file.readAsBytes();

          setState(() {
            originalText = "${translate('fileLoaded')}: ${result.files.single.name}";
            _textController.text = "${translate('fileLoaded')}: ${result.files.single.name}";
            isProcessing = true;
          });

          try {
            // Extrage mai întâi textul din fișier
            final extractedText = await OnlineSummarization().extractTextFromFile(
                fileBytes,
                result.files.single.name
            );

            // Actualizează interfața cu textul extras
            setState(() {
              originalText = extractedText;
              _textController.text = extractedText;
            });

            // Sumarizează textul extras
            final summary = await OnlineSummarization().summarizeFile(
                fileBytes,
                result.files.single.name,
                summaryPercentage / 100,
                selectedLanguage
            );

            setState(() {
              summarizedText = summary;
              isProcessing = false;
            });

            // Save to history
            _historyService.addToHistory(
              originalText: originalText,
              summarizedText: summary,
              timestamp: DateTime.now(),
              summaryPercentage: summaryPercentage,
              mode: isOnline ? 'online' : 'offline',
            );

          } catch (e) {
            setState(() {
              summarizedText = "${translate('fileLoadError')}: $e";
              isProcessing = false;
            });
          }
        } else {
          // When offline but not a text file
          setState(() {
            originalText = "${translate('cannotProcess')}: ${result.files.single.extension}";
            _textController.text = "${translate('cannotProcess')}: ${result.files.single.extension}";
          });
        }
      }
    } catch (e) {
      setState(() {
        originalText = "${translate('fileLoadError')}: $e";
        _textController.text = "${translate('fileLoadError')}: $e";
      });
    }
  }

  void summarize() async {
    if (originalText.trim().isEmpty) return;

    setState(() {
      isProcessing = true;
    });

    try {
      if (isOnline) {
        // Use online summarization
        final result = await OnlineSummarization().summarize(
            originalText,
            summaryPercentage / 100,
            selectedLanguage
        );
        setState(() {
          summarizedText = result;
        });

        // Save to history
        _historyService.addToHistory(
          originalText: originalText,
          summarizedText: result,
          timestamp: DateTime.now(),
          summaryPercentage: summaryPercentage,
          mode: 'online',
        );
      } else {
        // Use offline summarization
        final result = await OfflineSummarization().summarize(
            originalText,
            summaryPercentage / 100,
            selectedLanguage
        );
        setState(() {
          summarizedText = result;
        });

        // Save to history
        _historyService.addToHistory(
          originalText: originalText,
          summarizedText: result,
          timestamp: DateTime.now(),
          summaryPercentage: summaryPercentage,
          mode: 'offline',
        );
      }
    } catch (e) {
      setState(() {
        summarizedText = 'Error: $e';
      });
    } finally {
      setState(() {
        isProcessing = false;
      });
    }
  }

  void copyToClipboard() {
    if (summarizedText.isNotEmpty) {
      // Copy summarizedText to clipboard
      // Implementation depends on clipboard package
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(translate('copySuccess'))),
      );
    }
  }

  void showLanguageDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: Text(translate('schimbaLimba')),
          children: [
            SimpleDialogOption(
              onPressed: () => changeLanguage('română'),
              child: const Text('Română'),
            ),
            SimpleDialogOption(
              onPressed: () => changeLanguage('русский'),
              child: const Text('Русский'),
            ),
            SimpleDialogOption(
              onPressed: () => changeLanguage('english'),
              child: const Text('English'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: isDarkMode ? ThemeData.dark() : ThemeData.light(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(translate('appTitle')),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SettingsScreen(
                      isDarkMode: isDarkMode,
                      onThemeChanged: (bool value) async {
                        setState(() {
                          isDarkMode = value;
                        });
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool('isDarkMode', value);
                      },
                      selectedLanguage: selectedLanguage,
                      onLanguageChanged: (String language) {
                        setState(() {
                          selectedLanguage = language;
                        });
                        _saveLanguagePreference(language);
                      },
                      translations: translations,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        drawer: Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.blueGrey[800] : Colors.indigo,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      radius: 30,
                      child: Icon(Icons.auto_awesome, color: isDarkMode ? Colors.blueGrey[800] : Colors.indigo, size: 30),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      translate('appTitle'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: Text(translate('acasa')),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(translate('schimbaLimba')),
                onTap: () {
                  Navigator.pop(context);
                  showLanguageDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: Text(translate('istoric')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => HistoryScreen(
                        historyService: _historyService,
                        translations: translations,
                        selectedLanguage: selectedLanguage,
                        isDarkMode: isDarkMode,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: Text(translate('setari')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SettingsScreen(
                        isDarkMode: isDarkMode,
                        onThemeChanged: (bool value) async {
                          setState(() {
                            isDarkMode = value;
                          });
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setBool('isDarkMode', value);
                        },
                        selectedLanguage: selectedLanguage,
                        onLanguageChanged: (String language) {
                          setState(() {
                            selectedLanguage = language;
                          });
                          _saveLanguagePreference(language);
                        },
                        translations: translations,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.info),
                title: Text(translate('despre')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AboutScreen(
                        translations: translations,
                        selectedLanguage: selectedLanguage,
                        isDarkMode: isDarkMode,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Online/Offline Switch
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(translate('offline')),
                  Switch(
                    value: isOnline,
                    onChanged: (value) {
                      setState(() {
                        isOnline = value;
                      });
                    },
                  ),
                  Text(translate('online')),
                ],
              ),

              // Summary percentage slider
              Row(
                children: [
                  const Icon(Icons.format_align_left),
                  Expanded(
                    child: Slider(
                      value: summaryPercentage,
                      min: 10,
                      max: 90,
                      divisions: 8,
                      label: '${summaryPercentage.round()}%',
                      onChanged: (value) {
                        setState(() {
                          summaryPercentage = value;
                        });
                      },
                    ),
                  ),
                  Text('${summaryPercentage.round()}%'),
                ],
              ),

              // Original text input
              Card(
                elevation: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            translate('textOriginal'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.file_download),
                                onPressed: pickFile,
                                tooltip: 'Upload file',
                              ),
                              IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    originalText = '';
                                    _textController.clear();
                                    summarizedText = '';
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextField(
                        controller: _textController,
                        maxLines: 6,
                        decoration: InputDecoration(
                          hintText: translate('introduceText'),
                          border: InputBorder.none,
                        ),
                        onChanged: (value) {
                          setState(() {
                            originalText = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Summarize button
              ElevatedButton(
                onPressed: isProcessing ? null : summarize,
                child: isProcessing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(translate('sumarizeaza')),
              ),

              const SizedBox(height: 16),

              // Summary output
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              translate('rezumat'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              icon: const Icon(Icons.content_copy),
                              onPressed: summarizedText.isEmpty ? null : copyToClipboard,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: SingleChildScrollView(
                            child: Text(summarizedText),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}