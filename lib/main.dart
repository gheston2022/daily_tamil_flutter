import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:csv/csv.dart';

void main() {
  runApp(const DailyTamilApp());
}

class DailyTamilApp extends StatelessWidget {
  const DailyTamilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'தினத் தமிழ்',
      theme: ThemeData(
        primarySwatch: Colors.green,
        fontFamily: 'Sundaram',
      ),
      home: const TamilDictionaryScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TamilDictionaryScreen extends StatefulWidget {
  const TamilDictionaryScreen({super.key});

  @override
  State<TamilDictionaryScreen> createState() => _TamilDictionaryScreenState();
}

class _TamilDictionaryScreenState extends State<TamilDictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showClear = false;

  List<List<dynamic>> _allRows = [];
  List<List<dynamic>> _filteredRows = [];
  List<dynamic> _header = [];

  int _currentPage = 0;
  final int _pageSize = 50;

  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadCsv();

    _searchController.addListener(() {
      setState(() => _showClear = _searchController.text.isNotEmpty);
      _performSearch();
    });
  }

  Future<void> _loadCsv() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final String rawData = await rootBundle.loadString('assets/data/data.csv');
      List<List<dynamic>> csvList = const CsvToListConverter(eol: '\n').convert(rawData);

      if (csvList.isEmpty) throw Exception('CSV காலியாக உள்ளது');

      _header = csvList.first;
      final int columnCount = _header.length;

      // Filter and pad/fix rows to have exactly columnCount cells
      _allRows = csvList.sublist(1).where((row) => row.isNotEmpty).map((row) {
        // If row has fewer columns, pad with empty strings
        if (row.length < columnCount) {
          return row + List.filled(columnCount - row.length, '');
        }
        // If row has more columns, truncate
        if (row.length > columnCount) {
          return row.sublist(0, columnCount);
        }
        return row;
      }).toList();

      setState(() {
        _filteredRows = List.from(_allRows);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'CSV பிழை: $e';
      });
    }
  }

  void _listAll() {
    _searchController.clear();
    setState(() {
      _filteredRows = List.from(_allRows);
      _currentPage = 0;
    });
  }

  void _performSearch() {
    final String query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _filteredRows = List.from(_allRows);
        _currentPage = 0;
      });
      return;
    }

    final bool isEnglish = RegExp(r'^[a-zA-Z]', caseSensitive: false).hasMatch(query);

    List<List<dynamic>> filtered = [];

    for (var row in _allRows) {
      if (isEnglish) {
        if (row.length > 2 && (row[2] as String).toLowerCase().startsWith(query.toLowerCase())) {
          filtered.add(row);
        }
      } else {
        if (_startsWithExactTamil(row[0] as String, query)) {
          filtered.add(row);
        }
      }
    }

    if (isEnglish) {
      filtered.sort((a, b) => (a[2] as String).toLowerCase().compareTo((b[2] as String).toLowerCase()));
    } else {
      filtered.sort((a, b) => (a[0] as String).compareTo(b[0] as String));
    }

    setState(() {
      _filteredRows = filtered;
      _currentPage = 0;
    });
  }

  bool _startsWithExactTamil(String word, String query) {
    if (!word.startsWith(query)) return false;
    if (word.length == query.length) return true;
    final int nextCode = word.codeUnitAt(query.length);
    return !(nextCode >= 0x0BBE && nextCode <= 0x0BCD);
  }

  int get _totalPages => (_filteredRows.length / _pageSize).ceil();

  List<List<dynamic>> get _currentPageRows {
    final int start = _currentPage * _pageSize;
    final int end = (start + _pageSize).clamp(0, _filteredRows.length);
    return _filteredRows.sublist(start, end);
  }

  @override
  Widget build(BuildContext context) {
    // Loading state
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('தினத் தமிழ்'),
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF2E7D32)),
              SizedBox(height: 20),
              Text('CSV ஏற்றுகிறது...', style: TextStyle(fontFamily: 'Sundaram', fontSize: 18)),
            ],
          ),
        ),
      );
    }

    // Error state
    if (_errorMessage.isNotEmpty || _header.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('தினத் தமிழ்'),
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              _errorMessage.isEmpty ? 'CSV தரவு கிடைக்கவில்லை' : _errorMessage,
              style: const TextStyle(fontFamily: 'Sundaram', fontSize: 18, color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    // Normal UI when data is loaded
    final int displayed = _currentPageRows.length;
    final int total = _filteredRows.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('தினத் தமிழ்', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(fontFamily: 'Sundaram', fontSize: 18),
              decoration: InputDecoration(
                hintText: 'தேடுக / Search...',
                hintStyle: const TextStyle(fontFamily: 'Sundaram'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _showClear
                    ? IconButton(icon: const Icon(Icons.clear), onPressed: () => _searchController.clear())
                    : null,
                border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
          ),

          // Buttons & Record Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              children: [
                ElevatedButton(
                  onPressed: _listAll,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
                  child: const Text('List All', style: TextStyle(color: Colors.white, fontFamily: 'Sundaram')),
                ),
                const Spacer(),
                Text(
                  '$displayed of $total records',
                  style: const TextStyle(fontFamily: 'Sundaram', fontSize: 16),
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Table
          Expanded(
            child: Column(
              children: [
                // Pagination above table
                if (_totalPages > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Text(
                            '<',
                            style: TextStyle(
                              fontFamily: 'Sundaram',
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                          onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          'Page ${_currentPage + 1} of $_totalPages',
                          style: const TextStyle(fontFamily: 'Sundaram', fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: const Text(
                            '>',
                            style: TextStyle(
                              fontFamily: 'Sundaram',
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                          onPressed: _currentPage < _totalPages - 1 ? () => setState(() => _currentPage++) : null,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                // Table with horizontal scroll
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: 420, // total width of the table (adjust if needed)
                      child: SingleChildScrollView(
                        // This enables vertical scrolling for the rows
                        child: DataTable(
                          headingRowHeight: 36,
                          dataRowMinHeight: 40,
                          dataRowMaxHeight: 100,
                          headingRowColor: WidgetStateProperty.all(const Color(0xFF2E7D32)),
                          columnSpacing: 8,
                          horizontalMargin: 8,
                          columns: _header.asMap().entries.map((entry) {
                            int idx = entry.key;
                            String label = entry.value.toString();

                            double width;
                            if (idx == 0) width = 125;     // Tamil word – widest
                            else if (idx == 1) width = 120; // Tamil meaning
                            else width = 120;               // English

                            return DataColumn(
                              label: SizedBox(
                                width: width,
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    fontFamily: 'Sundaram',
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            );
                          }).toList(),
                          rows: _currentPageRows.map((row) => DataRow(
                            cells: row.asMap().entries.map((cellEntry) {
                              int idx = cellEntry.key;
                              String cellText = cellEntry.value.toString();

                              double width;
                              if (idx == 0) width = 125;
                              else if (idx == 1) width = 120;
                              else width = 120;

                              return DataCell(
                                SizedBox(
                                  width: width,
                                  child: Text(
                                    cellText,
                                    style: const TextStyle(
                                      fontFamily: 'Sundaram',
                                      fontSize: 15,
                                    ),
                                    softWrap: true,
                                  ),
                                ),
                              );
                            }).toList(),
                          )).toList(),
                          border: TableBorder.all(color: Colors.grey.shade400, width: 1),
                        ),
                      ),
                    ),
                  ),
                ),
                // 50 dp bottom margin
                const SizedBox(height: 40),
              ],
            ),
          ),

        ],
      ),
    );
  }
}