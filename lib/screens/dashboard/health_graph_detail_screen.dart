import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:aarogyam/models/health_analytics.dart';
import 'package:aarogyam/services/health_analytics_service.dart';
import 'package:aarogyam/utils/app_colors.dart';

class HealthGraphDetailScreen extends StatelessWidget {
  final HealthGraph graph;
  final HealthAnalyticsService service;
  final String patientId;
  final VoidCallback onAddValue;
  final VoidCallback onDelete;

  const HealthGraphDetailScreen({
    super.key,
    required this.graph,
    required this.service,
    required this.patientId,
    required this.onAddValue,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    debugPrint('\n--- STEP 4: StreamBuilder Rebuild Triggered ---');
    debugPrint('Current Selected Graph ID: ${graph.graphId}');

    return Scaffold(
      appBar: AppBar(title: Text(graph.graphTitle), actions: [
        IconButton(icon: const Icon(Icons.add), onPressed: onAddValue),
        IconButton(icon: const Icon(Icons.delete), onPressed: onDelete)
      ]),
      body: StreamBuilder<List<GraphRecord>>(
      stream: service.getRecordsStream(graph.graphId),
      builder: (context, snapshot) {
        debugPrint('\n--- STEP 4: StreamBuilder Status ---');
        debugPrint('Connection State: ${snapshot.connectionState}');
        debugPrint('hasData: ${snapshot.hasData}');
        debugPrint('hasError: ${snapshot.hasError}');
        
        if (snapshot.hasError) {
           debugPrint('X. Firestore Stream Error: ${snapshot.error}');
        }
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          debugPrint('Status: Waiting for stream data...');
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen));
        }

        final records = snapshot.data ?? [];
        debugPrint('\n--- STEP 2: Verify Record Query ---');
        debugPrint('Firestore Query: collection("graph_records").where("graphId", isEqualTo: "${graph.graphId}")');
        debugPrint('Number of graph_records returned: ${records.length}');
        
        if (records.isNotEmpty) {
          debugPrint('\n--- STEP 3: Verify graphId Matching ---');
          for (var i = 0; i < records.length; i++) {
            final record = records[i];
            debugPrint('Record $i - Record ID: ${record.recordId}, graphId: ${record.graphId} (Matches Selected: ${record.graphId == graph.graphId})');
          }
        } else {
          debugPrint('X. Zero records returned! Stream yielded an empty list.');
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderCard(context, records.length),
              const SizedBox(height: 24),
              if (records.isNotEmpty) ...[
                _buildChartCard(records, graph),
                const SizedBox(height: 24),
                _buildHistoryTable(context, records, graph),
              ] else
                _buildEmptyRecordsState(context),
            ],
          ),
        );
      },
      ),
    );
  }

  Widget _buildEmptyRecordsState(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.data_usage,
              size: 48,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No Health Records Yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Add your first value to start generating the graph.',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onAddValue,
            icon: const Icon(Icons.add),
            label: const Text('Add First Reading'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, int totalRecords) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 200, maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${graph.graphTitle} (${graph.unit})',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (graph.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        graph.description,
                        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Prepared For: ${graph.patientName}',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Prepared By: ${graph.creatorName} (${graph.creatorRole})',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _buildChip(Icons.calendar_today, 'Created: ${DateFormat('dd MMM yyyy').format(graph.createdAt)}'),
                        _buildChip(Icons.data_usage, 'Total Records: $totalRecords'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: onAddValue,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Value'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: const Text('Delete Graph', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoftWhite,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildChartCard(List<GraphRecord> records, HealthGraph graph) {
    if (records.isEmpty) {
      return const Center(child: Text('No Data Available'));
    }

    final sortedRecords = List<GraphRecord>.from(records)..sort((a, b) => a.date.compareTo(b.date));

    final double latest = sortedRecords.last.value;
    final double highest = sortedRecords.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final double lowest = sortedRecords.map((e) => e.value).reduce((a, b) => a < b ? a : b);
    final double average = sortedRecords.map((e) => e.value).reduce((a, b) => a + b) / sortedRecords.length;

    final spots = sortedRecords.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.value);
    }).toList();
    
    debugPrint('\n--- STEP 5: Verify FlSpot Creation ---');
    debugPrint('Generated FlSpot Count: ${spots.length}');
    for (var i = 0; i < spots.length; i++) {
      debugPrint('FlSpot(${spots[i].x.toInt()},${spots[i].y.toInt()})');
    }
    if (spots.isEmpty) {
      debugPrint('X. FlSpot generation returned an empty list!');
    }

    final Color graphColor = Color(int.parse(graph.colorHex.replaceFirst('#', '0xFF')));
    
    final minXValue = 0.0;
    final maxXValue = sortedRecords.length <= 1 ? 1.0 : (sortedRecords.length - 1).toDouble();
    final minYValue = highest == lowest ? lowest - 10 : lowest - (highest - lowest) * 0.2;
    final maxYValue = highest == lowest ? highest + 10 : highest + (highest - lowest) * 0.2;
    final isCurvedValue = true; // Temporary for logging

    debugPrint('\n--- STEP 6: Verify LineChart Input ---');
    debugPrint('spots.length: ${spots.length}');
    debugPrint('isCurved value: $isCurvedValue');
    debugPrint('graph color: $graphColor');
    debugPrint('minX: $minXValue, maxX: $maxXValue');
    debugPrint('minY: $minYValue, maxY: $maxYValue');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analytics Overview',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _buildStatItem('Latest', latest, graphColor, graph.unit),
              _buildStatItem('Highest', highest, Colors.redAccent, graph.unit),
              _buildStatItem('Lowest', lowest, Colors.blueAccent, graph.unit),
              _buildStatItem('Average', average, Colors.orangeAccent, graph.unit),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            width: double.infinity,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: sortedRecords.length <= 1 ? 1 : (sortedRecords.length - 1).toDouble(),
                minY: highest == lowest ? lowest - 10 : lowest - (highest - lowest) * 0.2,
                maxY: highest == lowest ? highest + 10 : highest + (highest - lowest) * 0.2,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (touchedSpot) => Colors.blueGrey.shade800,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((LineBarSpot touchedSpot) {
                        final record = sortedRecords[touchedSpot.spotIndex];
                        return LineTooltipItem(
                          '${DateFormat('dd MMM yyyy').format(record.date)}\n',
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          children: [
                            TextSpan(
                              text: '${record.value} ${graph.unit}\n',
                              style: TextStyle(color: graphColor, fontWeight: FontWeight.w900, fontSize: 14),
                            ),
                            if (record.note.isNotEmpty)
                              TextSpan(
                                text: record.note,
                                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.normal, fontSize: 11),
                              ),
                          ],
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: graphColor,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: graphColor.withValues(alpha: 0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('dd MMM yy').format(sortedRecords.first.date),
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              Text(
                DateFormat('dd MMM yy').format(sortedRecords.last.date),
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, double value, Color color, String unit) {
    String valueStr = value.toStringAsFixed(1);
    if (valueStr.endsWith('.0')) {
      valueStr = value.toStringAsFixed(0);
    }
    return Container(
      constraints: const BoxConstraints(minWidth: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$valueStr $unit',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTable(BuildContext context, List<GraphRecord> records, HealthGraph graph) {
    final reversedRecords = records.reversed.toList();
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Record History',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Value', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Unit', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Note', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: reversedRecords.map((r) {
                return DataRow(
                  cells: [
                    DataCell(Text(DateFormat('dd MMM yyyy').format(r.date))),
                    DataCell(Text(r.value.toStringAsFixed(1).replaceAll('.0', ''))),
                    DataCell(Text(graph.unit)),
                    DataCell(Text(r.note.isEmpty ? '-' : r.note)),
                    DataCell(Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                          onPressed: () => _showEditValueDialog(context, r),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                          onPressed: () => service.deleteRecord(r.recordId, graph.graphId),
                        ),
                      ],
                    )),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditValueDialog(BuildContext context, GraphRecord record) async {
    final valueController = TextEditingController(text: record.value.toString());
    final noteController = TextEditingController(text: record.note);
    final formKey = GlobalKey<FormState>();
    DateTime selectedDate = record.date;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Value'),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (d != null) {
                        setState(() => selectedDate = d);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                          const Icon(Icons.calendar_today, size: 20, color: AppColors.primaryGreen),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: valueController,
                    decoration: const InputDecoration(
                      labelText: 'Value *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Required';
                      if (double.tryParse(v) == null) return 'Invalid number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: noteController,
                    decoration: const InputDecoration(
                      labelText: 'Note (Optional)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    await service.updateRecord(record.recordId, graph.graphId, {
                      'date': Timestamp.fromDate(selectedDate),
                      'value': double.parse(valueController.text),
                      'note': noteController.text.trim(),
                    });
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Update'),
              ),
            ],
          );
        });
      },
    );
  }
}
