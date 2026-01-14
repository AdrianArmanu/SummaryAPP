import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:summarai/services/history_service.dart';

class HistoryScreen extends StatefulWidget {
  final HistoryService historyService;
  final Map<String, Map<String, String>> translations;
  final String selectedLanguage;
  final bool isDarkMode;

  const HistoryScreen({
    Key? key,
    required this.historyService,
    required this.translations,
    required this.selectedLanguage,
    required this.isDarkMode,
  }) : super(key: key);

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<HistoryItem> _historyItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
    });

    final items = await widget.historyService.getHistory();

    setState(() {
      _historyItems = items;
      _isLoading = false;
    });
  }

  Future<void> _deleteItem(int index) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(translate('deleteConfirmTitle')),
        content: Text(translate('deleteConfirmMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(translate('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.historyService.deleteHistoryItem(index);
              _loadHistory();
            },
            child: Text(translate('delete')),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllHistory() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(translate('clearAllTitle')),
        content: Text(translate('clearAllMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(translate('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.historyService.clearHistory();
              _loadHistory();
            },
            child: Text(translate('clearAll')),
          ),
        ],
      ),
    );
  }

  void _showDetails(HistoryItem item) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('dd.MM.yyyy HH:mm').format(item.timestamp),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: widget.isDarkMode ? Colors.white70 : Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "${translate('original')}:",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                height: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    item.originalText,
                    style: TextStyle(
                      color: widget.isDarkMode ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "${translate('summary')}:",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                height: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    item.summarizedText,
                    style: TextStyle(
                      color: widget.isDarkMode ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text("${translate('percentage')}: ${item.summaryPercentage.round()}%"),
                  const SizedBox(width: 16),
                  Text("${translate('mode')}: ${item.mode}"),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(translate('closeDetails')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String translate(String key) {
    final map = {
      'română': {
        'history': 'Istoric',
        'emptyHistory': 'Nu există înregistrări în istoric',
        'deleteConfirmTitle': 'Șterge înregistrarea',
        'deleteConfirmMessage': 'Sigur doriți să ștergeți această înregistrare?',
        'clearAllTitle': 'Șterge tot istoricul',
        'clearAllMessage': 'Sigur doriți să ștergeți tot istoricul?',
        'cancel': 'Anulează',
        'delete': 'Șterge',
        'clearAll': 'Șterge tot',
        'original': 'Original',
        'summary': 'Rezumat',
        'percentage': 'Procentaj',
        'mode': 'Mod',
        'date': 'Data',
        'viewDetails': 'Vezi detalii',
        'closeDetails': 'Închide',
      },
      'русский': {
        'history': 'История',
        'emptyHistory': 'Нет записей в истории',
        'deleteConfirmTitle': 'Удалить запись',
        'deleteConfirmMessage': 'Вы уверены, что хотите удалить эту запись?',
        'clearAllTitle': 'Очистить всю историю',
        'clearAllMessage': 'Вы уверены, что хотите очистить всю историю?',
        'cancel': 'Отмена',
        'delete': 'Удалить',
        'clearAll': 'Очистить все',
        'original': 'Оригинал',
        'summary': 'Сводка',
        'percentage': 'Процент',
        'mode': 'Режим',
        'date': 'Дата',
        'viewDetails': 'Просмотр деталей',
        'closeDetails': 'Закрыть',
      },
      'english': {
        'history': 'History',
        'emptyHistory': 'No history records',
        'deleteConfirmTitle': 'Delete record',
        'deleteConfirmMessage': 'Are you sure you want to delete this record?',
        'clearAllTitle': 'Clear all history',
        'clearAllMessage': 'Are you sure you want to clear all history?',
        'cancel': 'Cancel',
        'delete': 'Delete',
        'clearAll': 'Clear All',
        'original': 'Original',
        'summary': 'Summary',
        'percentage': 'Percentage',
        'mode': 'Mode',
        'date': 'Date',
        'viewDetails': 'View details',
        'closeDetails': 'Close',
      },
    };

    return map[widget.selectedLanguage]?[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(translate('history')),
        actions: [
          if (_historyItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_forever),
              onPressed: _clearAllHistory,
              tooltip: translate('clearAll'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _historyItems.isEmpty
          ? Center(child: Text(translate('emptyHistory')))
          : ListView.builder(
        itemCount: _historyItems.length,
        itemBuilder: (context, index) {
          final item = _historyItems[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: ListTile(
              title: Text(
                DateFormat('dd.MM.yyyy HH:mm').format(item.timestamp),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                item.summarizedText.length > 50
                    ? '${item.summarizedText.substring(0, 50)}...'
                    : item.summarizedText,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.visibility),
                    onPressed: () => _showDetails(item),
                    tooltip: translate('viewDetails'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _deleteItem(index),
                    tooltip: translate('delete'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}