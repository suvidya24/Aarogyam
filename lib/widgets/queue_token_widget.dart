import 'package:flutter/material.dart';

/// A hospital-style queue token badge for displaying appointment queue numbers.
///
/// Replaces small inline queue number text with a prominent, bold `TOKEN / NNN` card.
/// Responsive: adapts size for Desktop, Tablet, and Mobile.
class QueueTokenWidget extends StatelessWidget {
  /// The raw queue number string (e.g. `3`, `25`, `003`, null).
  final String? queueNumber;

  /// The status color for the token accent (optional theming).
  final Color? accentColor;

  /// Size variant for different screen types.
  final QueueTokenSize size;

  const QueueTokenWidget({
    super.key,
    this.queueNumber,
    this.accentColor,
    this.size = QueueTokenSize.medium,
  });

  /// Factory constructor that picks the right size from MediaQuery width.
  factory QueueTokenWidget.responsive({
    Key? key,
    required BuildContext context,
    String? queueNumber,
    Color? accentColor,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final tokenSize = width > 1200
        ? QueueTokenSize.large
        : (width > 600 ? QueueTokenSize.medium : QueueTokenSize.small);
    return QueueTokenWidget(
      key: key,
      queueNumber: queueNumber,
      accentColor: accentColor,
      size: tokenSize,
    );
  }

  String _formatQueueNumber(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '---';
    final n = int.tryParse(raw.trim());
    if (n != null) {
      return n.toString().padLeft(3, '0');
    }
    return raw.trim();
  }

  @override
  Widget build(BuildContext context) {
    final formattedNumber = _formatQueueNumber(queueNumber);
    final accent = accentColor ?? const Color(0xFF2563EB);

    double boxSize;
    double labelFontSize;
    double numberFontSize;
    double borderRad;

    switch (size) {
      case QueueTokenSize.large:
        boxSize = 88;
        labelFontSize = 11;
        numberFontSize = 26;
        borderRad = 16;
        break;
      case QueueTokenSize.medium:
        boxSize = 76;
        labelFontSize = 10;
        numberFontSize = 22;
        borderRad = 14;
        break;
      case QueueTokenSize.small:
        boxSize = 62;
        labelFontSize = 9;
        numberFontSize = 18;
        borderRad = 12;
        break;
    }

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accent, accent.withValues(alpha: 0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(borderRad),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'TOKEN',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: labelFontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Container(
            height: 1,
            width: boxSize * 0.55,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 4),
          Text(
            formattedNumber,
            style: TextStyle(
              color: Colors.white,
              fontSize: numberFontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

enum QueueTokenSize { small, medium, large }
