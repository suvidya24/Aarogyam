import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PatientNameDisplay extends StatefulWidget {
  final String patientId;
  final String? initialName;
  final TextStyle? style;
  final String prefix;

  const PatientNameDisplay({
    super.key,
    required this.patientId,
    this.initialName,
    this.style,
    this.prefix = 'Prepared For: ',
  });

  @override
  State<PatientNameDisplay> createState() => _PatientNameDisplayState();
}

class _PatientNameDisplayState extends State<PatientNameDisplay> {
  String? _resolvedName;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialName == null || widget.initialName!.isEmpty || widget.initialName == 'Unknown Patient') {
      _fetchName();
    } else {
      _resolvedName = widget.initialName;
    }
  }

  Future<void> _fetchName() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(widget.patientId).get();
      if (doc.exists && mounted) {
        setState(() {
          _resolvedName = doc.data()?['fullName'] as String?;
        });
      }
    } catch (e) {
      // Ignore
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Text(
        '${widget.prefix}Loading...',
        style: widget.style?.copyWith(color: Colors.grey) ?? const TextStyle(color: Colors.grey),
      );
    }
    
    return Text(
      '${widget.prefix}${_resolvedName ?? 'Unknown Patient'}',
      style: widget.style,
    );
  }
}
