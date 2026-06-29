// Removed dart:io import
import 'package:flutter/material.dart';
import 'package:aarogyam/theme/patient_theme.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/chat_message_model.dart';
import '../../providers/chat_provider.dart';
import '../../utils/app_colors.dart';

class AIChatbotScreen extends StatefulWidget {
  const AIChatbotScreen({super.key});

  @override
  State<AIChatbotScreen> createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Speech simulation state
  bool _isListening = false;

  // Track message count for smart scrolling
  int _previousMessageCount = 0;
  bool _previousIsSending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatProvider = context.read<ChatProvider>();
      chatProvider.initialize();
      chatProvider.createNewChat();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Smart scroll
  void _checkAndScroll(ChatProvider chatProvider) {
    final currentCount = chatProvider.messages.length;
    final currentIsSending = chatProvider.isSending;

    if (currentCount > _previousMessageCount) {
      _scrollToBottom();
    }

    if (currentIsSending && !_previousIsSending) {
      _scrollToBottom();
    }

    _previousMessageCount = currentCount;
    _previousIsSending = currentIsSending;
  }

  // Simulated Voice recognition (Speech to Text)
  void _toggleListening(ChatProvider chatProvider) {
    if (!_isListening) {
      setState(() {
        _isListening = true;
        _messageController.text = "I have fever";
      });

      // Simulate natural speech processing for 1.5 seconds, then auto send
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && _isListening) {
          setState(() {
            _isListening = false;
          });
          if (_messageController.text.trim().isNotEmpty) {
            _sendMessage(chatProvider);
          }
        }
      });
    } else {
      setState(() {
        _isListening = false;
      });
    }
  }

  // Attachment Options Modal
  void _showAttachmentOptions(BuildContext context, ChatProvider chatProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final options = [
          {'icon': Icons.camera_alt_rounded, 'label': 'Camera', 'action': () => _pickImage(ImageSource.camera, chatProvider)},
          {'icon': Icons.photo_library_rounded, 'label': 'Gallery', 'action': () => _pickImage(ImageSource.gallery, chatProvider)},
          {'icon': Icons.picture_as_pdf_rounded, 'label': 'PDF Report', 'action': () => _pickFile('pdf', chatProvider)},
          {'icon': Icons.description_rounded, 'label': 'Medical Report', 'action': () => _pickFile('report', chatProvider)},
          {'icon': Icons.receipt_long_rounded, 'label': 'Prescription', 'action': () => _pickFile('prescription', chatProvider)},
          {'icon': Icons.biotech_rounded, 'label': 'Laboratory Report', 'action': () => _pickFile('lab', chatProvider)},
        ];

        return LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            int columns = 2;
            double initialHeight = 0.65;

            if (width > 900) {
              columns = 4;
              initialHeight = 0.55;
            } else if (width > 600) {
              columns = 3;
              initialHeight = 0.60;
            } else {
              columns = 2;
              initialHeight = 0.65;
            }

            return DraggableScrollableSheet(
              initialChildSize: initialHeight,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              expand: false,
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Attach File / Report',
                            style: TextStyle(
                              fontSize: 18, 
                              fontWeight: FontWeight.bold, 
                              color: PatientTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: GridView.builder(
                              controller: scrollController,
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                childAspectRatio: 1.1,
                              ),
                              itemCount: options.length,
                              itemBuilder: (context, index) {
                                final opt = options[index];
                                return InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    Navigator.pop(context);
                                    (opt['action'] as VoidCallback)();
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: Colors.grey.shade200),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: PatientTheme.primaryTealStart.withValues(alpha: 0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(opt['icon'] as IconData, color: PatientTheme.primaryTealStart, size: 28),
                                        ),
                                        const SizedBox(height: 12),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                          child: Text(
                                            opt['label'] as String,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // Handle picking image
  Future<void> _pickImage(ImageSource source, ChatProvider chatProvider) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: source);
      if (image == null) return;

      // Show temporary uploading state
      final tempId = DateTime.now().millisecondsSinceEpoch.toString();
      final userMessage = ChatMessage(
        id: tempId,
        sessionId: chatProvider.currentSession!.id,
        userId: '',
        text: 'Uploading image...',
        sender: MessageSender.user,
        timestamp: DateTime.now(),
        messageType: 'image',
      );
      chatProvider.addUserMessage(userMessage);

      // Upload to Firebase Storage
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${image.name}';
      String? downloadUrl;
      final bytes = await image.readAsBytes();
      downloadUrl = await chatProvider.uploadChatFile(
        fileBytes: bytes,
        fileName: fileName,
        mimeType: 'image/jpeg',
      );

      if (downloadUrl != null) {
        // Send final message
        await chatProvider.sendMessage(
          text: 'Uploaded image: ${image.name}',
          messageType: 'image',
          imageUrl: downloadUrl,
        );
      }
    } catch (e) {
      debugPrint('Error picking/uploading image: $e');
    }
  }

  // Handle picking PDF / Report file
  Future<void> _pickFile(String type, ChatProvider chatProvider) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;

      // Show temporary uploading state
      final tempId = DateTime.now().millisecondsSinceEpoch.toString();
      final userMessage = ChatMessage(
        id: tempId,
        sessionId: chatProvider.currentSession!.id,
        userId: '',
        text: 'Uploading report...',
        sender: MessageSender.user,
        timestamp: DateTime.now(),
        messageType: file.extension == 'pdf' ? 'pdf' : 'image',
      );
      chatProvider.addUserMessage(userMessage);

      // Upload to Firebase Storage
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      String? downloadUrl;
      final String mimeType = file.extension == 'pdf' ? 'application/pdf' : 'image/jpeg';

      if (file.bytes != null) {
        downloadUrl = await chatProvider.uploadChatFile(
          fileBytes: file.bytes,
          fileName: fileName,
          mimeType: mimeType,
        );
      }

      if (downloadUrl != null) {
        // Send final message
        await chatProvider.sendMessage(
          text: 'Uploaded report: ${file.name}',
          messageType: file.extension == 'pdf' ? 'pdf' : 'image',
          fileUrl: file.extension == 'pdf' ? downloadUrl : null,
          imageUrl: file.extension != 'pdf' ? downloadUrl : null,
        );
      }
    } catch (e) {
      debugPrint('Error picking/uploading file: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1024;

    return PopScope(
      canPop: !context.watch<ChatProvider>().isSidebarOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final chatProvider = context.read<ChatProvider>();
        if (chatProvider.isSidebarOpen) {
          if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
            _scaffoldKey.currentState?.closeDrawer();
          }
          chatProvider.closeSidebar();
        }
      },
      child: Consumer<ChatProvider>(
        builder: (context, chatProvider, child) {
          // Smart scroll
          _checkAndScroll(chatProvider);

          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: PatientTheme.pageBg,
            drawer: !isDesktop ? _buildMobileDrawer(chatProvider) : null,
            onDrawerChanged: (isOpened) {
              if (isOpened != chatProvider.isSidebarOpen) {
                if (isOpened) {
                  chatProvider.openSidebar();
                } else {
                  chatProvider.closeSidebar();
                }
              }
            },
            body: Row(
              children: [
                if (isDesktop) _buildDesktopSidebar(chatProvider),
                Expanded(
                  child: Column(
                    children: [
                      _buildAppBar(chatProvider, isDesktop: isDesktop),
                      Expanded(
                        child: chatProvider.isInitializingChat
                            ? const SizedBox.shrink()
                            : chatProvider.currentSession == null
                                ? _buildWelcomeScreen(chatProvider)
                                : _buildChatArea(chatProvider),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDesktopSidebar(ChatProvider chatProvider) {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          _buildSidebarHeader(chatProvider),
          Expanded(child: _buildSessionList(chatProvider)),
        ],
      ),
    );
  }

  Widget _buildMobileDrawer(ChatProvider chatProvider) {
    return Drawer(
      child: Column(
        children: [
          _buildSidebarHeader(chatProvider, isDrawer: true),
          Expanded(child: _buildSessionList(chatProvider)),
        ],
      ),
    );
  }

  Widget _buildSidebarHeader(ChatProvider chatProvider, {bool isDrawer = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(gradient: PatientTheme.primaryGradient),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Colors.white24,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chat_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Aarogyam AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isDrawer)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  chatProvider.createNewChat();
                  if (isDrawer) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('New Chat'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PatientTheme.pageBg,
                  foregroundColor: PatientTheme.primaryTealStart,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionList(ChatProvider chatProvider) {
    final groupedSessions = chatProvider.groupedSessions;
    final hasSessions = groupedSessions.values.any((list) => list.isNotEmpty);

    if (!hasSessions) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, color: Colors.grey.shade400, size: 48),
            const SizedBox(height: 16),
            Text(
              'No chat history',
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: groupedSessions.entries
          .where((entry) => entry.value.isNotEmpty)
          .map((entry) => _buildSessionGroup(entry.key, entry.value, chatProvider))
          .toList(),
    );
  }

  Widget _buildSessionGroup(String groupName, List<ChatSession> sessions, ChatProvider chatProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(
            groupName,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
        ...sessions.map((session) => _buildSessionTile(session, chatProvider)),
      ],
    );
  }

  Widget _buildSessionTile(ChatSession session, ChatProvider chatProvider) {
    final isSelected = chatProvider.currentSession?.id == session.id;

    return ListTile(
      selected: isSelected,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      leading: Icon(
        Icons.chat_bubble_outline,
        color: isSelected ? PatientTheme.primaryTealStart : Colors.grey.shade400,
        size: 20,
      ),
      title: Text(
        session.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isSelected ? PatientTheme.primaryTealStart : Colors.black87,
          fontSize: 13,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, size: 18),
        color: Colors.red.shade400,
        onPressed: () => _confirmDelete(session, chatProvider),
        tooltip: 'Delete chat',
      ),
      onTap: () {
        chatProvider.selectSession(session);
        if (MediaQuery.of(context).size.width <= 1024) {
          Navigator.pop(context);
        }
      },
    );
  }

  void _confirmDelete(ChatSession session, ChatProvider chatProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Chat'),
        content: const Text('Are you sure you want to delete this conversation? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              chatProvider.deleteSession(session.id);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(ChatProvider chatProvider, {required bool isDesktop}) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 16 : 8,
        12,
        16,
        12,
      ),
      decoration: const BoxDecoration(gradient: PatientTheme.primaryGradient),
      child: SafeArea(
        child: Row(
          children: [
            if (!isDesktop)
              IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                onPressed: () {
                  if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
                    _scaffoldKey.currentState?.closeDrawer();
                    chatProvider.closeSidebar();
                  } else {
                    _scaffoldKey.currentState?.openDrawer();
                    chatProvider.openSidebar();
                  }
                },
              ),
            const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 28),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Health Assistant',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Your personal healthcare companion',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.info_outline, color: Colors.white70),
              onPressed: () => _showDisclaimer(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeScreen(ChatProvider chatProvider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: PatientTheme.primaryTealStart.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(Icons.health_and_safety_rounded, size: 64, color: Colors.white),
          ),
          const SizedBox(height: 32),
          const Text(
            'Aarogyam AI Health Assistant',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: PatientTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your personal healthcare companion powered by AI',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: PatientTheme.textPrimary),
          ),
          const SizedBox(height: 20),
          _buildQuickActions(chatProvider),
          const SizedBox(height: 40),
          _buildDisclaimerCard(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildQuickActions(ChatProvider chatProvider) {
    final actions = [
      {'icon': Icons.medical_services, 'label': 'Symptoms', 'type': QuickActionType.symptoms},
      {'icon': Icons.medication, 'label': 'Medicines', 'type': QuickActionType.medicines},
      {'icon': Icons.restaurant, 'label': 'Diet', 'type': QuickActionType.diet},
      {'icon': Icons.calendar_today, 'label': 'Appointments', 'type': QuickActionType.appointments},
      {'icon': Icons.description, 'label': 'Reports', 'type': QuickActionType.reports},
      {'icon': Icons.people, 'label': 'Doctors', 'type': QuickActionType.doctors},
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: actions.map((action) {
        return ActionChip(
          avatar: Icon(action['icon'] as IconData, color: PatientTheme.primaryTealStart, size: 20),
          label: Text(action['label'] as String),
          backgroundColor: PatientTheme.pageBg,
          side: BorderSide(color: PatientTheme.primaryTealStart.withValues(alpha: 0.3)),
          onPressed: () => _sendQuickAction(chatProvider, action['type'] as QuickActionType),
        );
      }).toList(),
    );
  }

  void _sendQuickAction(ChatProvider chatProvider, QuickActionType type) {
    String message = '';
    switch (type) {
      case QuickActionType.symptoms:
        message = 'Tell me about common symptoms and when to see a doctor.';
        break;
      case QuickActionType.medicines:
        message = 'What should I know about taking medications safely?';
        break;
      case QuickActionType.diet:
        message = 'Give me tips for a healthy diet and nutrition.';
        break;
      case QuickActionType.appointments:
        message = 'How do I book and prepare for a doctor appointment?';
        break;
      case QuickActionType.reports:
        message = 'How should I organize and manage my medical reports?';
        break;
      case QuickActionType.doctors:
        message = 'What should I look for when choosing a doctor?';
        break;
      case QuickActionType.none:
        return;
    }

    _messageController.text = message;
    _sendMessage(chatProvider, quickActionType: type);
  }

  Widget _buildDisclaimerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        border: Border.all(color: Colors.amber.shade200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.amber.shade700),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              '⚠️ This AI provides general health information only. Always consult a qualified healthcare professional for medical advice.',
              style: TextStyle(fontSize: 12, color: Color(0xFF78350F)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatArea(ChatProvider chatProvider) {
    return Column(
      children: [
        Expanded(child: _buildMessageList(chatProvider)),
        _buildTypingIndicator(chatProvider),
        _buildInputArea(chatProvider),
      ],
    );
  }

  Widget _buildMessageList(ChatProvider chatProvider) {
    final messages = chatProvider.messages;

    if (messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return _buildMessageBubble(message, chatProvider);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message, ChatProvider chatProvider) {
    final isUser = message.sender == MessageSender.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) _buildAvatar(isAI: true),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: _buildBubbleContainer(message, isUser),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _buildAvatar(isAI: false),
        ],
      ),
    );
  }

  Widget _buildAvatar({required bool isAI}) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: isAI ? const LinearGradient(colors: AppColors.brandGradientColors) : null,
        color: isAI ? null : Colors.grey.shade300,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: isAI ? PatientTheme.primaryTealStart.withValues(alpha: 0.3) : Colors.black12,
            blurRadius: 4,
          ),
        ],
      ),
      child: Icon(
        isAI ? Icons.smart_toy_rounded : Icons.person,
        color: Colors.white,
        size: 20,
      ),
    );
  }

  Widget _buildBubbleContainer(ChatMessage message, bool isUser) {
    return Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isUser ? PatientTheme.primaryTealStart : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isUser ? 18 : 4),
          bottomRight: Radius.circular(isUser ? 4 : 18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle Image Uploads Inline
          if (message.messageType == 'image' && message.imageUrl != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  message.imageUrl!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 100,
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: Icon(Icons.broken_image_rounded, size: 40, color: Colors.grey),
                      ),
                    );
                  },
                ),
              ),
            ),
          
          // Handle PDF Cards
          if (message.messageType == 'pdf' && message.fileUrl != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Card(
                elevation: 0,
                color: isUser ? Colors.white24 : Colors.grey.shade100,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf_rounded, color: Colors.red, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          message.text.replaceAll('Uploaded report: ', ''),
                          style: TextStyle(
                            color: isUser ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          Text(
            message.text,
            style: TextStyle(
              color: isUser ? Colors.white : Colors.black87,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DateFormat('HH:mm').format(message.timestamp),
                style: TextStyle(
                  color: isUser ? Colors.white70 : Colors.grey.shade500,
                  fontSize: 11,
                ),
              ),
              if (!isUser && message.isLocalKnowledge == true) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified, size: 10, color: Colors.green),
                      const SizedBox(width: 2),
                      Text(
                        'Verified',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(ChatProvider chatProvider) {
    if (!chatProvider.isSending) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: AppColors.brandGradientColors),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 5,
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PulsingDot(delay: 0),
                SizedBox(width: 4),
                _PulsingDot(delay: 200),
                SizedBox(width: 4),
                _PulsingDot(delay: 400),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(ChatProvider chatProvider) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).padding.bottom + 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.attach_file, color: Colors.grey.shade600),
                          onPressed: () => _showAttachmentOptions(context, chatProvider),
                          tooltip: 'Attach file',
                        ),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            focusNode: _focusNode,
                            decoration: const InputDecoration(
                              hintText: 'Ask about symptoms, medicines, diet...',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                            ),
                            maxLines: null,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(chatProvider),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _isListening ? Icons.mic : Icons.mic_none,
                            color: _isListening ? Colors.red : Colors.grey.shade600,
                          ),
                          onPressed: () => _toggleListening(chatProvider),
                          tooltip: 'Voice input',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                chatProvider.isSending
                    ? Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: AppColors.brandGradientColors),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: AppColors.brandGradientColors),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          onPressed: () => _sendMessage(chatProvider),
                          icon: const Icon(Icons.send_rounded, color: Colors.white),
                        ),
                      ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'AI provides general information. Consult a doctor for medical advice.',
              style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _sendMessage(ChatProvider chatProvider, {QuickActionType? quickActionType}) {
    final text = _messageController.text.trim();
    if (text.isEmpty || chatProvider.isSending) return;

    _messageController.clear();
    _focusNode.unfocus();

    // Add user message immediately to the local list
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sessionId: chatProvider.currentSession!.id,
      userId: '',
      text: text,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
      quickActionType: quickActionType,
      messageType: 'text',
    );

    chatProvider.addUserMessage(userMessage);

    // Send to provider
    chatProvider.sendMessage(text: text, quickActionType: quickActionType);
  }

  void _showDisclaimer(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: PatientTheme.primaryTealStart),
            SizedBox(width: 8),
            Text('Healthcare Disclaimer'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Important Information:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text(
                '• This AI assistant provides general health information only.\n'
                '• It is NOT a substitute for professional medical advice.\n'
                '• Always consult a qualified healthcare provider.\n'
                '• In case of emergency, call emergency services.\n'
                '• Do not delay seeking professional medical advice.',
              ),
              SizedBox(height: 16),
              Text('Data Privacy:', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text(
                '• Your chat history is stored securely.\n'
                '• We follow healthcare data protection standards.\n'
                '• Your information is never shared with third parties.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('I Understand'),
          ),
        ],
      ),
    );
  }
}

/// Continuously pulsing dot widget for the typing indicator
class _PulsingDot extends StatefulWidget {
  final int delay;
  const _PulsingDot({required this.delay});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _animation = Tween<double>(begin: 0, end: -6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: PatientTheme.primaryTealStart,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }
}