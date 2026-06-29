import 'package:flutter/material.dart';
import 'package:aarogyam/utils/admin_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/providers/auth_provider.dart';

class SidebarItem {
  const SidebarItem({
    required this.label,
    required this.icon,
    this.isHidden = false,
  });

  final String label;
  final IconData icon;
  final bool isHidden;
}

class PremiumAdminSidebar extends StatelessWidget {
  const PremiumAdminSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.footer,
    this.isCollapsed = false,
  });

  final List<SidebarItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Widget? footer;
  final bool isCollapsed;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final user = auth.appUser;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: isCollapsed ? 88 : 280,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 25,
            offset: const Offset(4, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            // Header Section
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 12 : 24),
              child: Row(
                mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AdminTheme.primary,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(color: AdminTheme.primary.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 24),
                  ).animate().scale(delay: 200.ms, duration: 400.ms, curve: Curves.easeOutBack),
                  if (!isCollapsed) ...[
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Aarogyam',
                            style: AdminTheme.heading.copyWith(
                              color: Colors.white,
                              fontSize: 20,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.circle, color: Color(0xFF10B981), size: 6).animate(onPlay: (c) => c.repeat(reverse: true)).fade(duration: 1.seconds),
                                const SizedBox(width: 4),
                                const Text('SYSTEM ONLINE', style: TextStyle(color: Color(0xFF10B981), fontSize: 8, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ).animate().fade(delay: 300.ms).slideX(begin: -0.1),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Admin Profile Snippet
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isCollapsed ? 12 : 24),
              child: Container(
                padding: EdgeInsets.all(isCollapsed ? 8 : 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(isCollapsed ? 12 : 16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Row(
                  mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: isCollapsed ? 18 : 20,
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                      backgroundImage: user?.profileImage != null ? NetworkImage(user!.profileImage!) : null,
                      child: user?.profileImage == null ? const Icon(Icons.person, color: Colors.white70, size: 20) : null,
                    ),
                    if (!isCollapsed) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.fullName ?? 'Admin',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              user?.subRole ?? 'Super Administrator',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            if (!isCollapsed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: const Text('MAIN MENU', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1.0)),
              ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final item = items[i];
                  if (item.isHidden) return const SizedBox.shrink();
                  final selected = i == selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _SidebarTile(
                      label: item.label,
                      icon: item.icon,
                      selected: selected,
                      isLogout: item.label.toLowerCase() == 'logout',
                      onTap: () => onSelect(i),
                      isCollapsed: isCollapsed,
                    ).animate().fade(delay: (400 + i * 40).ms).slideX(begin: -0.1),
                  );
                },
              ),
            ),
            if (footer != null) footer!,
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SidebarTile extends StatefulWidget {
  const _SidebarTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.isLogout = false,
    this.isCollapsed = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool isLogout;
  final bool isCollapsed;

  @override
  State<_SidebarTile> createState() => _SidebarTileState();
}

class _SidebarTileState extends State<_SidebarTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final isLogout = widget.isLogout;
    
    return Stack(
      children: [
        // 1. Background layer
        Positioned.fill(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: selected 
                  ? const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF3B82F6)]) 
                  : isLogout
                      ? LinearGradient(colors: [
                          _hover ? const Color(0xFFEF4444).withValues(alpha: 0.20) : const Color(0xFFEF4444).withValues(alpha: 0.12),
                          _hover ? const Color(0xFFEF4444).withValues(alpha: 0.20) : const Color(0xFFEF4444).withValues(alpha: 0.12),
                        ])
                      : LinearGradient(colors: [
                          _hover ? Colors.white.withValues(alpha: 0.08) : Colors.transparent,
                          _hover ? Colors.white.withValues(alpha: 0.08) : Colors.transparent,
                        ]),
              borderRadius: BorderRadius.circular(14),
              border: Border(
                left: BorderSide(
                  color: (!selected && _hover && !isLogout) ? Colors.white.withValues(alpha: 0.3) : Colors.transparent,
                  width: (!selected && _hover && !isLogout) ? 3 : 0,
                ),
              ),
              boxShadow: selected ? [
                BoxShadow(color: const Color(0xFF3B82F6).withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))
              ] : null,
            ),
          ),
        ),
        
        // 2. Content layer (completely decoupled from background)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.isCollapsed ? 12 : 16, vertical: 12),
          child: Row(
            mainAxisAlignment: widget.isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(
                widget.icon, 
                color: selected 
                    ? Colors.white 
                    : isLogout 
                        ? (_hover ? const Color(0xFFFCA5A5) : const Color(0xFFF87171))
                        : (_hover ? Colors.white : const Color(0xFFCBD5E1)), 
                size: widget.isCollapsed ? 24 : 20,
              ),
              if (!widget.isCollapsed) ...[
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminTheme.body.copyWith(
                      color: selected 
                          ? Colors.white 
                          : isLogout 
                              ? (_hover ? const Color(0xFFFCA5A5) : const Color(0xFFF87171))
                              : (_hover ? Colors.white : const Color(0xFFE2E8F0)),
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 16)
              ],
            ],
          ),
        ),
        
        // 3. Interaction & Ripple layer
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: widget.onTap,
              onHover: (val) => setState(() => _hover = val),
            ),
          ),
        ),
      ],
    );
  }
}
