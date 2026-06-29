import 'package:aarogyam/models/health_analytics.dart';

import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/services/health_analytics_service.dart';
import 'package:aarogyam/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'health_graph_detail_screen.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HealthAnalyticsScreen extends StatefulWidget {
  final String? patientId;
  final String? patientName;
  final bool hideAppBar;
  const HealthAnalyticsScreen({
    super.key, 
    this.patientId, 
    this.patientName,
    this.hideAppBar = false,
  });

  @override
  State<HealthAnalyticsScreen> createState() => _HealthAnalyticsScreenState();
}

class _HealthAnalyticsScreenState extends State<HealthAnalyticsScreen> {
  final HealthAnalyticsService _service = HealthAnalyticsService();
  
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppAuthProvider>().firebaseUser;
    final patientId = widget.patientId ?? user?.uid ?? '';

    return Scaffold(
      backgroundColor: AppColors.backgroundSoftWhite,
      appBar: widget.hideAppBar ? null : AppBar(
        title: const Text(
          'Health Analytics',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.headerGradient,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (patientId.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ElevatedButton.icon(
                onPressed: () {
                  HealthGraphDialogs.showCreateGraphDialog(
                    context,
                    patientId: patientId,
                    patientName: widget.patientName,
                    service: _service,
                    onGraphCreated: (graph) {

                      HealthGraphDialogs.showAddValueDialog(
                        context,
                        graph: graph,
                        patientId: patientId,
                        service: _service,
                      );
                    },
                  );
                },
                icon: const Icon(Icons.add, size: 20),
                label: const Text('New Graph'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: patientId.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<HealthGraph>>(
              stream: _service.getGraphsStream(patientId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  debugPrint('Health Analytics Stream Error: ${snapshot.error}');
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen));
                }

                final graphs = snapshot.data ?? [];
                
                if (graphs.isEmpty) {
                  return _buildEmptyState(patientId);
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: graphs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final graph = graphs[index];
                    return HealthGraphCard(
                      graph: graph,
                      patientId: patientId,
                      service: _service,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HealthGraphDetailScreen(
                              graph: graph,
                              patientId: patientId,
                              service: _service,
                              onAddValue: () => HealthGraphDialogs.showAddValueDialog(context, graph: graph, patientId: patientId, service: _service),
                              onDelete: () async {
                                await _service.deleteGraph(graph.graphId);
                                if (context.mounted) Navigator.pop(context);
                              },
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
      ),
    );
  }

  
    Widget _buildEmptyState(String patientId) {
    return Center(
      child: SingleChildScrollView(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.ssid_chart_rounded,
                  size: 80,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'No Health Analytics Yet',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'Create your first graph to start tracking your health progress.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  HealthGraphDialogs.showCreateGraphDialog(
                    context,
                    patientId: patientId,
                    patientName: widget.patientName,
                    service: _service,
                    onGraphCreated: (graph) {

                      HealthGraphDialogs.showAddValueDialog(
                        context,
                        graph: graph,
                        patientId: patientId,
                        service: _service,
                      );
                    },
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Create First Graph', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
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


class HealthGraphCard extends StatelessWidget {
  final HealthGraph graph;
  final String patientId;
  final HealthAnalyticsService service;
  final VoidCallback onTap;

  const HealthGraphCard({
    super.key,
    required this.graph,
    required this.patientId,
    required this.service,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      graph.graphTitle,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Unit: ',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryGreen),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Patient: ', style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text('Created By:  ()', style: const TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              StreamBuilder<List<GraphRecord>>(
                stream: service.getRecordsStream(graph.graphId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final records = snapshot.data ?? [];
                  
                  String latestValue = '--';
                  if (records.isNotEmpty) {
                    final sorted = List<GraphRecord>.from(records)..sort((a, b) => b.date.compareTo(a.date));
                    latestValue = sorted.first.value.toStringAsFixed(1).replaceAll('.0', '');
                  }

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Latest Value', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('$latestValue ${graph.unit}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primaryGreen)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Total Records', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HealthGraphDialogs {
  static Future<void> showCreateGraphDialog(
    BuildContext context, {
    required String patientId,
    String? patientName,
    required HealthAnalyticsService service,
    Function(HealthGraph)? onGraphCreated,
  }) async {
    final titleController = TextEditingController();
    final unitController = TextEditingController();
    final descController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final List<Map<String, String>> colorOptions = [
      {'name': 'Black', 'hex': '#000000'},
      {'name': 'Blue', 'hex': '#2196F3'},
      {'name': 'Green', 'hex': '#4CAF50'},
      {'name': 'Red', 'hex': '#F44336'},
      {'name': 'Purple', 'hex': '#9C27B0'},
      {'name': 'Orange', 'hex': '#FF9800'},
      {'name': 'Pink', 'hex': '#E91E63'},
      {'name': 'Teal', 'hex': '#009688'},
    ];
    String selectedColor = '#000000';

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create New Graph'),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Graph Title *',
                          hintText: 'e.g. Blood Sugar',
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: unitController,
                        decoration: const InputDecoration(
                          labelText: 'Graph Unit *',
                          hintText: 'e.g. mg/dL, kg',
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Unit is required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: descController,
                        decoration: const InputDecoration(
                          labelText: 'Description (Optional)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      const Text('Line Color', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: colorOptions.map((colorMap) {
                          final isSelected = selectedColor == colorMap['hex'];
                          final colorValue = Color(int.parse(colorMap['hex']!.replaceFirst('#', '0xFF')));
                          return InkWell(
                            onTap: () => setDialogState(() => selectedColor = colorMap['hex']!),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: colorValue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected ? AppColors.primaryGreen : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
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
                      final authUser = context.read<AppAuthProvider>().appUser;
                      
                      final newGraph = HealthGraph(
                        graphId: '', 
                        patientId: patientId,
                        patientName: patientName ?? authUser?.fullName ?? 'Unknown Patient',
                        creatorId: authUser?.uid ?? '',
                        creatorName: authUser?.fullName ?? 'Unknown',
                        creatorRole: authUser?.role ?? 'Patient',
                        graphTitle: titleController.text.trim(),
                        description: descController.text.trim(),
                        unit: unitController.text.trim(),
                        colorHex: selectedColor,
                        createdAt: DateTime.now(),
                        updatedAt: DateTime.now(),
                      );
                      final newGraphId = await service.createGraph(newGraph);
                      final savedGraph = HealthGraph(
                        graphId: newGraphId,
                        patientId: newGraph.patientId,
                        patientName: newGraph.patientName,
                        creatorId: newGraph.creatorId,
                        creatorName: newGraph.creatorName,
                        creatorRole: newGraph.creatorRole,
                        graphTitle: newGraph.graphTitle,
                        description: newGraph.description,
                        unit: newGraph.unit,
                        colorHex: newGraph.colorHex,
                        createdAt: newGraph.createdAt,
                        updatedAt: newGraph.updatedAt,
                      );
                      if (context.mounted) {
                        Navigator.pop(context);
                        if (onGraphCreated != null) {
                          onGraphCreated(savedGraph);
                        }
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Create'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  static Future<void> showAddValueDialog(
    BuildContext context, {
    required HealthGraph graph,
    required String patientId,
    required HealthAnalyticsService service,
  }) async {
    final valueController = TextEditingController();
    final noteController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    DateTime selectedDate = DateTime.now();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('Add Reading'),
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
                      hintText: 'e.g. After breakfast',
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
                    final record = GraphRecord(
                      recordId: '',
                      graphId: graph.graphId,
                      patientId: patientId,
                      date: selectedDate,
                      value: double.parse(valueController.text),
                      note: noteController.text.trim(),
                      createdAt: DateTime.now(),
                    );
                    await service.addRecord(record);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );
  }
}
