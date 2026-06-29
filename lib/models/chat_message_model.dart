import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageSender { user, assistant }

enum QuickActionType {
  symptoms,
  medicines,
  diet,
  appointments,
  reports,
  doctors,
  none
}

class ChatMessage {
  final String id;
  final String sessionId;
  final String userId;
  final String text;
  final MessageSender sender;
  final DateTime timestamp;
  final QuickActionType? quickActionType;
  final bool? isLocalKnowledge;
  final String messageType; // 'text', 'image', 'pdf', 'report', 'voice'
  final String? imageUrl;
  final String? fileUrl;
  final String? language;

  ChatMessage({
    required this.id,
    required this.sessionId,
    required this.userId,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.quickActionType,
    this.isLocalKnowledge,
    this.messageType = 'text',
    this.imageUrl,
    this.fileUrl,
    this.language,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      sessionId: data['sessionId'] ?? '',
      userId: data['userId'] ?? '',
      text: data['text'] ?? '',
      sender: data['sender'] == 'user' ? MessageSender.user : MessageSender.assistant,
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      quickActionType: data['quickActionType'] != null
          ? QuickActionType.values.firstWhere(
              (e) => e.name == data['quickActionType'],
              orElse: () => QuickActionType.none,
            )
          : null,
      isLocalKnowledge: data['isLocalKnowledge'],
      messageType: data['messageType'] ?? 'text',
      imageUrl: data['imageUrl'],
      fileUrl: data['fileUrl'],
      language: data['language'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'sessionId': sessionId,
      'userId': userId,
      'text': text,
      'sender': sender == MessageSender.user ? 'user' : 'assistant',
      'timestamp': Timestamp.fromDate(timestamp),
      'messageType': messageType,
      if (quickActionType != null && quickActionType != QuickActionType.none)
        'quickActionType': quickActionType!.name,
      if (isLocalKnowledge != null) 'isLocalKnowledge': isLocalKnowledge,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (fileUrl != null) 'fileUrl': fileUrl,
      if (language != null) 'language': language,
    };
  }

  ChatMessage copyWith({
    String? id,
    String? sessionId,
    String? userId,
    String? text,
    MessageSender? sender,
    DateTime? timestamp,
    QuickActionType? quickActionType,
    bool? isLocalKnowledge,
    String? messageType,
    String? imageUrl,
    String? fileUrl,
    String? language,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      userId: userId ?? this.userId,
      text: text ?? this.text,
      sender: sender ?? this.sender,
      timestamp: timestamp ?? this.timestamp,
      quickActionType: quickActionType ?? this.quickActionType,
      isLocalKnowledge: isLocalKnowledge ?? this.isLocalKnowledge,
      messageType: messageType ?? this.messageType,
      imageUrl: imageUrl ?? this.imageUrl,
      fileUrl: fileUrl ?? this.fileUrl,
      language: language ?? this.language,
    );
  }
}

class ChatSession {
  final String id;
  final String userId;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;

  ChatSession({
    required this.id,
    required this.userId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ChatSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatSession(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? 'New Chat',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  ChatSession copyWith({
    String? id,
    String? userId,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ChatSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}