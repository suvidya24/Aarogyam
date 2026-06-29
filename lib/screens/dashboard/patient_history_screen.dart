import 'package:flutter/material.dart';

class PatientHistoryScreen extends StatefulWidget {
  const PatientHistoryScreen({super.key});

  @override
  State<PatientHistoryScreen> createState() => _PatientHistoryScreenState();
}

class _PatientHistoryScreenState extends State<PatientHistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  
  final List<Map<String, dynamic>> _records = [];
  bool _isLoading = false;
  bool _hasMore = false;
  
  String _searchQuery = '';
  String _selectedFilter = 'All Time'; // 'All Time', 'Today', 'This Week', 'This Month'
  


  @override
  void initState() {
    super.initState();
    _fetchRecords(refresh: true);
    
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 && !_isLoading && _hasMore) {
        _fetchRecords();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchRecords({bool refresh = false}) async {
    if (_isLoading) return;
    
    setState(() {
      _isLoading = true;
      if (refresh) {
        _records.clear();
        _hasMore = false;
      }
    });

    try {
      await Future.delayed(const Duration(milliseconds: 500));
      List<Map<String, dynamic>> dummyData = [
        {
          'patientName': 'John Doe',
          'doctorName': 'Smith',
          'status': 'Completed',
          'disease': 'Fever',
          'prescriptionDate': '2023-10-01',
          'time': '10:00 AM',
          'medicines': 'Paracetamol',
        },
        {
          'patientName': 'Jane Doe',
          'doctorName': 'Smith',
          'status': 'Active',
          'disease': 'Cough',
          'prescriptionDate': '2023-10-02',
          'time': '11:00 AM',
          'medicines': 'Cough Syrup',
        }
      ];

      if (_searchQuery.isNotEmpty) {
        dummyData = dummyData.where((p) {
          return p['patientName'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();
      }

      setState(() {
        _records.addAll(dummyData);
        _hasMore = false;
      });
    } catch (e) {
      debugPrint('Error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onSearchChanged(String val) {
    setState(() {
      _searchQuery = val;
    });
    // Debounce or search immediately
    _fetchRecords(refresh: true);
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
    _fetchRecords(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Patient History'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search & Filter Section
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by Patient Name, Email, or Date...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onSubmitted: _onSearchChanged,
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'All Time',
                        isSelected: _selectedFilter == 'All Time',
                        onTap: () => _onFilterChanged('All Time'),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Today',
                        isSelected: _selectedFilter == 'Today',
                        onTap: () => _onFilterChanged('Today'),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'This Week',
                        isSelected: _selectedFilter == 'This Week',
                        onTap: () => _onFilterChanged('This Week'),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'This Month',
                        isSelected: _selectedFilter == 'This Month',
                        onTap: () => _onFilterChanged('This Month'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // List Section
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _fetchRecords(refresh: true),
              child: _records.isEmpty && !_isLoading
                  ? const Center(child: Text('No patient history found.'))
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _records.length + (_hasMore ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index == _records.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        
                        final record = _records[index];
                        return _HistoryCard(record: record);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.indigo : Colors.transparent,
          border: Border.all(color: isSelected ? Colors.indigo : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final Map<String, dynamic> record;

  const _HistoryCard({required this.record});

  @override
  Widget build(BuildContext context) {
    String summary = record['disease'] ?? 'General Consultation';
    Color statusColor;
    if (record['status'].toString().toLowerCase() == 'completed') {
      statusColor = Colors.blue;
    } else if (record['status'].toString().toLowerCase() == 'active') {
      statusColor = Colors.green;
    } else {
      statusColor = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.indigo.withValues(alpha: 0.1),
                      child: Text(
                        (record['patientName'] ?? '').isNotEmpty ? record['patientName'][0].toUpperCase() : '?',
                        style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record['patientName'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Dr. ${record['doctorName'] ?? ''}',
                            style: const TextStyle(color: Colors.blueGrey, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  (record['status'] ?? '').toString().toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                '${record['prescriptionDate'] ?? ''} • ${record['time'] ?? ''}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.medical_information_rounded, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  summary,
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
