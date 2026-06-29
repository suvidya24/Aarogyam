import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/chat_message_model.dart';
import '../services/chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();

  // State variables
  List<ChatSession> _sessions = [];
  List<ChatMessage> _messages = [];
  ChatSession? _currentSession;
  bool _isLoading = false;
  bool _isSending = false;
  bool _isInitializingChat = true; // New flag to prevent UI flicker
  String? _error;
  bool _isSidebarOpen = false;

  // Stream subscription for current session messages
  StreamSubscription<List<ChatMessage>>? _messagesSubscription;
  
  // Stream subscription for all sessions of current user
  StreamSubscription<List<ChatSession>>? _sessionsSubscription;

  // Getters
  List<ChatSession> get sessions => _sessions;
  List<ChatMessage> get messages => _messages;
  ChatSession? get currentSession => _currentSession;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get isInitializingChat => _isInitializingChat;
  String? get error => _error;
  bool get isSidebarOpen => _isSidebarOpen;

  // Grouped sessions for sidebar
  Map<String, List<ChatSession>> get groupedSessions {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final older = <ChatSession>[];
    final todaySessions = <ChatSession>[];
    final yesterdaySessions = <ChatSession>[];

    for (final session in _sessions) {
      final sessionDate = DateTime(
        session.updatedAt.year,
        session.updatedAt.month,
        session.updatedAt.day,
      );

      if (sessionDate == today) {
        todaySessions.add(session);
      } else if (sessionDate == yesterday) {
        yesterdaySessions.add(session);
      } else {
        older.add(session);
      }
    }

    return {
      'Today': todaySessions,
      'Yesterday': yesterdaySessions,
      'Older': older,
    };
  }

  // Sidebar state management
  void toggleSidebar() {
    _isSidebarOpen = !_isSidebarOpen;
    notifyListeners();
  }

  void closeSidebar() {
    if (_isSidebarOpen) {
      _isSidebarOpen = false;
      notifyListeners();
    }
  }

  void openSidebar() {
    if (!_isSidebarOpen) {
      _isSidebarOpen = true;
      notifyListeners();
    }
  }

  // Initialize and listen to sessions
  void initialize() {
    if (_sessionsSubscription != null) {
      debugPrint('[ChatProvider] Already initialized session listener. Skipping duplicate.');
      return;
    }
    _sessionsSubscription = _chatService.getUserSessions().listen(
      (sessions) {
        _sessions = sessions;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('[Firestore] Error loading user sessions: $error');
        notifyListeners();
      },
    );
  }

  // Cancel existing message stream subscription
  void _cancelMessagesSubscription() {
    _messagesSubscription?.cancel();
    _messagesSubscription = null;
  }

  // Listen to messages for current session (ascending order from Firestore)
  void _listenToSession(String sessionId) {
    _cancelMessagesSubscription();

    bool isFirstSnapshot = true;

    _messagesSubscription =
        _chatService.getSessionMessages(sessionId).listen(
      (messages) {
        _messages = messages;

        if (isFirstSnapshot) {
          isFirstSnapshot = false;
          _isLoading = false;
        }

        notifyListeners();
      },
      onError: (error) {
        // If Firestore listener fails (e.g. index build in progress),
        // we log it and continue with empty or existing context.
        debugPrint('[Firestore] History Missing: $error');
        if (isFirstSnapshot) {
          isFirstSnapshot = false;
          _isLoading = false;
        }
        notifyListeners();
      },
    );
  }

  // Create new chat session
  Future<void> createNewChat() async {
    try {
      _isLoading = true;
      _isInitializingChat = true;
      notifyListeners();

      _cancelMessagesSubscription();

      final sessionId = await _chatService.createChatSession();
      final session = ChatSession(
        id: sessionId,
        userId: '',
        title: 'New Chat',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _currentSession = session;
      _messages = [];

      // Save welcome message to Firestore
      final welcomeMessage = ChatMessage(
        id: 'welcome_$sessionId',
        sessionId: sessionId,
        userId: _chatService.currentUserId ?? '',
        text: 'Hello! I am Aarogyam AI, your digital health assistant. I can conduct an initial symptom assessment for: \n'
            '• Fever\n'
            '• Back Pain / Neck Pain\n'
            '• Headache\n'
            '• Diabetes / Blood Sugar concerns\n\n'
            'Please describe what you are experiencing, or upload a medical report for analysis.\n\n'
            '⚠️ Disclaimer: Aarogyam AI provides informational assessments only and does not provide medical diagnoses.',
        sender: MessageSender.assistant,
        timestamp: DateTime.now(),
        messageType: 'text',
      );
      await _chatService.saveMessage(welcomeMessage);

      // Listen to the session stream!
      _listenToSession(sessionId);
      
      _isInitializingChat = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error occurred: $e');
      _error = e.toString();
      _isLoading = false;
      _isInitializingChat = false;
      notifyListeners();
    }
  }

  // Select existing chat session
  Future<void> selectSession(ChatSession session) async {
    try {
      _isLoading = true;
      _currentSession = session;
      _messages = [];
      notifyListeners();

      // Start listening
      _listenToSession(session.id);
    } catch (e) {
      debugPrint('Error occurred: $e');
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add user message to local list immediately (called from UI)
  void addUserMessage(ChatMessage message) {
    _messages = List<ChatMessage>.from(_messages)..add(message);
    notifyListeners();
  }

  // Upload a chat file
  Future<String?> uploadChatFile({
    dynamic file,
    Uint8List? fileBytes,
    required String fileName,
    required String mimeType,
  }) async {
    return await _chatService.uploadChatFile(
      file: file,
      fileBytes: fileBytes,
      fileName: fileName,
      mimeType: mimeType,
    );
  }

  // Send message — saves to Firestore and gets AI response
  Future<void> sendMessage({
    required String text,
    QuickActionType? quickActionType,
    String messageType = 'text',
    String? imageUrl,
    String? fileUrl,
  }) async {
    if (_currentSession == null) return;

    try {
      _isSending = true;
      notifyListeners();

      debugPrint('User message received: $text');

      // Save user message to Firestore
      try {
        await _chatService.sendUserMessage(
          sessionId: _currentSession!.id,
          text: text,
          messageType: messageType,
          imageUrl: imageUrl,
          fileUrl: fileUrl,
          quickActionType: quickActionType,
        );
      } catch (e) {
        debugPrint('Error saving user message: $e');
      }

      // Update session title if it's the first message
      if (_currentSession!.title == 'New Chat' && text.isNotEmpty) {
        try {
          await _chatService.updateSessionTitle(_currentSession!.id, text);
          _currentSession = _currentSession!.copyWith(title: text);
        } catch (e) {
          debugPrint('Error updating title: $e');
        }
      }

      // Get AI response
      try {
        final aiMessage = await _chatService.getAndSaveAIResponse(
          sessionId: _currentSession!.id,
          userQuery: text.isNotEmpty ? text : "Uploaded a file.",
          cachedHistory: _messages,
        );
        
        // Ensure no duplicate messages when adding locally
        if (!_messages.any((m) => m.id == aiMessage.id)) {
          _messages = List<ChatMessage>.from(_messages)..add(aiMessage);
        }
      } catch (e) {
        debugPrint('Error occurred: $e');
        // Fallback response if the AI service request completely fails
        final fallbackMessage = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          sessionId: _currentSession!.id,
          userId: '',
          text: "Sorry, I am unable to respond right now. Please try again.",
          sender: MessageSender.assistant,
          timestamp: DateTime.now(),
          messageType: 'text',
        );
        if (!_messages.any((m) => m.id == fallbackMessage.id)) {
          _messages = List<ChatMessage>.from(_messages)..add(fallbackMessage);
        }
        debugPrint('AI response added');
        debugPrint('Chat updated');
      }

      _isSending = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error occurred: $e');
      _error = e.toString();
      _isSending = false;
      notifyListeners();
    }
  }

  // Delete chat session
  Future<void> deleteSession(String sessionId) async {
    try {
      // Optimistic UI updates
      _sessions = _sessions.where((session) => session.id != sessionId).toList();
      if (_currentSession?.id == sessionId) {
        _cancelMessagesSubscription();
        _currentSession = null;
        _messages = [];
      }
      notifyListeners();

      // Delete on Firestore
      await _chatService.deleteChatSession(sessionId);
    } catch (e) {
      debugPrint('Error occurred: $e');
      _error = e.toString();
      notifyListeners();
    }
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelMessagesSubscription();
    _sessionsSubscription?.cancel();
    _sessionsSubscription = null;
    super.dispose();
  }
}