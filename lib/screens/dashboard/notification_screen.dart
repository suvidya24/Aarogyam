import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/providers/notification_provider.dart';
import 'package:aarogyam/models/notification_model.dart';
import 'package:aarogyam/widgets/notification_widget.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Account & Registration',
    'Appointments',
    'Prescriptions & Diet',
    'Consultations',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        centerTitle: false,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search notifications...',
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      final isSelected = _selectedCategory == category;
                      return ChoiceChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedCategory = category);
                          }
                        },
                        selectedColor: const Color(0xFF1565C0).withValues(alpha: 0.1),
                        labelStyle: TextStyle(
                          color: isSelected ? const Color(0xFF1565C0) : Colors.grey[700],
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected ? const Color(0xFF1565C0) : Colors.grey[300]!,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<List<NotificationModel>>(
              stream: context.watch<NotificationProvider>().getRecentNotificationsStream(limit: 50),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allNotifications = snapshot.data ?? [];
                final filteredNotifications = allNotifications.where((notif) {
                  // Text Search
                  final matchSearch = notif.title.toLowerCase().contains(_searchQuery) ||
                                      notif.message.toLowerCase().contains(_searchQuery);
                  if (!matchSearch) return false;

                  // Category Filter
                  if (_selectedCategory == 'All') return true;

                  switch (_selectedCategory) {
                    case 'Account & Registration':
                      return notif.type == 'system' || notif.type == 'userRegistered' || notif.type == 'systemAccountCreated';
                    case 'Appointments':
                      return notif.type.toLowerCase().contains('appointment') || notif.type == 'followUpScheduled';
                    case 'Prescriptions & Diet':
                      return notif.type.toLowerCase().contains('prescription') || notif.type.toLowerCase().contains('diet');
                    case 'Consultations':
                      return notif.type.toLowerCase().contains('consultation') || notif.type.toLowerCase().contains('report');
                    default:
                      return true;
                  }
                }).toList();

                if (filteredNotifications.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_off_rounded, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No notifications found', style: TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: filteredNotifications.length,
                  separatorBuilder: (_, __) => const Divider(height: 32),
                  itemBuilder: (context, index) {
                    final notif = filteredNotifications[index];
                    
                    // Mark as read when it appears (Optional auto-read logic)
                    if (!notif.isRead) {
                       context.read<NotificationProvider>().markAsRead(notif.id);
                    }
                    
                    return NotificationWidget(notification: notif);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
