import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:aarogyam/utils/admin_theme.dart';

class AdminStatCard extends StatefulWidget {
  const AdminStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.iconBgColor,
    required this.delay,
  });
  final String label, value;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final Color iconBgColor;
  final int delay;

  @override
  State<AdminStatCard> createState() => _AdminStatCardState();
}

class _AdminStatCardState extends State<AdminStatCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width > 800;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover && isDesktop ? 1.01 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
            boxShadow: [
              BoxShadow(
                color: widget.color,
                blurRadius: 0,
                offset: const Offset(-4, 0),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: _hover && isDesktop ? 0.08 : 0.04),
                blurRadius: _hover && isDesktop ? 20 : 12,
                offset: Offset(0, _hover && isDesktop ? 8 : 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () {}, // ripple effect
              borderRadius: BorderRadius.circular(20),
              splashColor: widget.color.withValues(alpha: 0.1),
              highlightColor: widget.color.withValues(alpha: 0.05),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: widget.iconBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(widget.icon, color: widget.color, size: 28),
                    ).animate().scale(delay: (widget.delay + 100).ms, duration: 400.ms, curve: Curves.easeOutBack),
                    const SizedBox(height: 16),
                    Text(
                      widget.value,
                      style: AdminTheme.heading.copyWith(
                        color: const Color(0xFF0F172A), 
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        height: 1.1,
                      ),
                    ).animate().fade(duration: 500.ms).slideY(begin: 0.2),
                    const SizedBox(height: 8),
                    Text(
                      widget.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AdminTheme.caption.copyWith(
                        color: const Color(0xFF334155), 
                        fontWeight: FontWeight.w600, 
                        fontSize: 14,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ).animate().fade(delay: widget.delay.ms, duration: 300.ms).slideY(begin: 0.1),
    );
  }
}
