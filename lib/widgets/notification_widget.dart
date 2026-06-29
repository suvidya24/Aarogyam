import 'package:flutter/material.dart';
import 'package:aarogyam/models/notification_model.dart';

class NotificationWidget extends StatelessWidget {
  final NotificationModel notification;

  const NotificationWidget({super.key, required this.notification});

  @override
  Widget build(BuildContext context) {
    // 1. Highlight New Account Creation
    final bool isAccountCreated = notification.title.toLowerCase().contains('account') || 
                                  notification.title.toLowerCase().contains('added') || 
                                  notification.title.toLowerCase().contains('joined');

    if (isAccountCreated && notification.type == 'system') {
      return _buildHighlightedCard();
    }

    // 2. Standard Categorization
    IconData iconData;
    Color iconColor;

    switch (notification.type) {
      // 🟢 Green: Account Created, Registration Successful, Diet Plan Saved
      case 'dietPlanAdded':
      case 'dietPlanUpdated':
      case 'userRegistered':
      case 'systemAccountCreated':
        iconData = Icons.check_circle_rounded;
        iconColor = Colors.green;
        break;

      // 🔵 Blue: Appointment Approved, Prescription Created
      case 'appointmentApproved':
        iconData = Icons.thumb_up_alt_rounded;
        iconColor = Colors.blue;
        break;
      case 'prescriptionCreated':
      case 'prescriptionUpdated':
        iconData = Icons.medication_rounded;
        iconColor = Colors.blue;
        break;

      // 🟡 Yellow: Follow-up Scheduled, Reminder, Consultation Started
      case 'followUpScheduled':
        iconData = Icons.calendar_month_rounded;
        iconColor = Colors.orange; // Yellow/Orange for visibility
        break;
      case 'consultationStarted':
        iconData = Icons.play_circle_fill_rounded;
        iconColor = Colors.orange;
        break;

      // 🔴 Red: Appointment Cancelled, Appointment Rejected, Consultation Error
      case 'appointmentRejected':
      case 'appointmentCancelled':
        iconData = Icons.cancel_rounded;
        iconColor = Colors.red;
        break;
      
      case 'reportUploaded':
      case 'reportUpdated':
      case 'documentUploaded':
        iconData = Icons.summarize_rounded;
        iconColor = Colors.indigo;
        break;
      
      case 'consultationCompleted':
      case 'appointmentCompleted':
        iconData = Icons.medical_services_rounded;
        iconColor = Colors.teal;
        break;

      case 'appointmentBooked':
      case 'appointmentReferred':
      case 'appointmentEscalated':
        iconData = Icons.calendar_today_rounded;
        iconColor = Colors.blue;
        break;

      case 'system':
        if (notification.title.contains('Log')) {
          iconData = Icons.login_rounded;
          iconColor = Colors.blueGrey;
        } else {
          iconData = Icons.info_outline_rounded;
          iconColor = Colors.grey;
        }
        break;

      default:
        iconData = Icons.info_outline_rounded;
        iconColor = Colors.grey;
    }

    return _buildStandardRow(iconData, iconColor);
  }

  Widget _buildHighlightedCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade50, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '🟢 ${notification.title}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: Colors.green,
                        ),
                      ),
                    ),
                    if (!notification.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  notification.message,
                  style: TextStyle(
                    color: Colors.green.shade800,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  'Time: ${_formatTime(notification.createdAt)}\nDate: ${_formatDate(notification.createdAt)}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandardRow(IconData iconData, Color iconColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(iconData, color: iconColor, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                notification.message,
                style: const TextStyle(
                  color: Colors.blueGrey,
                  fontSize: 13,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                '${_formatTime(notification.createdAt)} • ${_formatDate(notification.createdAt)}',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        if (!notification.isRead)
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $ampm';
  }

  String _formatDate(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}
