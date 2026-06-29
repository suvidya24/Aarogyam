// Removed dart:io import
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/chat_message_model.dart';
import '../models/prescription_model.dart';
import '../models/diet_wellness_plan.dart';

import 'ai_service.dart';


class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AIService _aiService = AIService();

  String? get _userId => _auth.currentUser?.uid;
  String? get currentUserId => _userId;

  /// Upload file to Firebase Storage
  Future<String?> uploadChatFile({
    dynamic file,
    Uint8List? fileBytes,
    required String fileName,
    required String mimeType,
  }) async {
    try {
      final ref = FirebaseStorage.instance.ref().child('chat_uploads/$fileName');
      
      UploadTask uploadTask;
      if (fileBytes != null) {
        uploadTask = ref.putData(
          fileBytes,
          SettableMetadata(contentType: mimeType),
        );
      } else {
        throw Exception("No file bytes available");
      }
      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      debugPrint('Error uploading file to storage: $e');
      return null;
    }
  }

  /// Automatically detect language of a query
  String detectLanguage(String text) {
    final lower = text.toLowerCase();
    
    // Common Marathi words/characters
    if (lower.contains('मला') || 
        lower.contains('आहे') || 
        lower.contains('ताप') || 
        lower.contains('आला') || 
        lower.contains('खोकला') || 
        lower.contains('माहिती') || 
        lower.contains('औषध') || 
        lower.contains('दुखणे') || 
        lower.contains('त्रास') || 
        lower.contains('झाला') ||
        lower.contains('डोकेदुखी') ||
        lower.contains('mala ') || 
        lower.contains('aahe') || 
        lower.contains('taap') || 
        lower.contains('khokla') || 
        lower.contains('doke') ||
        lower.contains('dukhnyat') ||
        lower.contains('trass')) {
      return 'mr';
    }
    
    // Common Hindi words/characters
    if (lower.contains('मुझे') || 
        lower.contains('है') || 
        lower.contains('बुखार') || 
        lower.contains('दर्द') || 
        lower.contains('दवाई') || 
        lower.contains('मदद') || 
        lower.contains('सरदर्द') || 
        lower.contains('खांसी') || 
        lower.contains('आया') || 
        lower.contains('क्या') ||
        lower.contains('mujhe') || 
        lower.contains('bukhar') || 
        lower.contains('dard') || 
        lower.contains('khansi') || 
        lower.contains('hai ')) {
      return 'hi';
    }
    
    // Devanagari regex fallback
    final devanagariRegex = RegExp(r'[\u0900-\u097F]');
    if (devanagariRegex.hasMatch(text)) {
      return 'hi';
    }
    return 'en';
  }

  /// Class representing a fallback symptom flow question
  /// Create a new chat session
  Future<String> createChatSession({String title = 'New Chat'}) async {
    if (_userId == null) throw Exception('User not authenticated');
    
    final session = ChatSession(
      id: '',
      userId: _userId!,
      title: title,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    
    final docRef = await _firestore.collection('chat_sessions').add(session.toFirestore());
    return docRef.id;
  }

  /// Get all chat sessions for current user
  Stream<List<ChatSession>> getUserSessions() {
    if (_userId == null) return Stream.value([]);
    
    return _firestore
        .collection('chat_sessions')
        .where('userId', isEqualTo: _userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatSession.fromFirestore(doc))
            .toList());
  }

  /// Get messages for a specific session
  Stream<List<ChatMessage>> getSessionMessages(String sessionId) {
    if (_userId == null) return Stream.value([]);
    
    return _firestore
        .collection('chat_messages')
        .where('sessionId', isEqualTo: sessionId)
        .where('userId', isEqualTo: _userId)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatMessage.fromFirestore(doc))
            .toList());
  }

  /// Save a chat message
  Future<void> saveMessage(ChatMessage message) async {
    if (_userId == null) throw Exception('User not authenticated');
    
    await _firestore.collection('chat_messages').doc(message.id).set(message.toFirestore());
    
    // Update session's updatedAt timestamp
    await _firestore.collection('chat_sessions').doc(message.sessionId).update({
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// Save user message and get response
  Future<ChatMessage> sendUserMessage({
    required String sessionId,
    required String text,
    String messageType = 'text',
    String? imageUrl,
    String? fileUrl,
    QuickActionType? quickActionType,
  }) async {
    if (_userId == null) throw Exception('User not authenticated');
    
    final message = ChatMessage(
      id: _firestore.collection('chat_messages').doc().id,
      sessionId: sessionId,
      userId: _userId!,
      text: text,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
      quickActionType: quickActionType,
      messageType: messageType,
      imageUrl: imageUrl,
      fileUrl: fileUrl,
      language: detectLanguage(text),
    );
    
    await saveMessage(message);
    return message;
  }

  /// Helper to check for emergency medical symptoms.
  bool _isEmergency(String text) {
    final lower = text.toLowerCase();

    // Chest Pain
    if (lower.contains('chest pain') ||
        lower.contains('chest tightness') ||
        lower.contains('pain in chest') ||
        lower.contains('pain in my chest') ||
        lower.contains('छातीत दुखणे') ||
        lower.contains('छाती में दर्द')) {
      return true;
    }

    // Difficulty Breathing
    if (lower.contains('difficulty breathing') ||
        lower.contains('breathing difficulty') ||
        lower.contains('short of breath') ||
        lower.contains('shortness of breath') ||
        lower.contains('cannot breathe') ||
        lower.contains('trouble breathing') ||
        lower.contains('श्वास घेण्यास त्रास') ||
        lower.contains('सांस लेने में तकलीफ')) {
      return true;
    }

    // Stroke Symptoms
    if (lower.contains('stroke') ||
        lower.contains('face drooping') ||
        lower.contains('slurred speech') ||
        lower.contains('arm weakness') ||
        lower.contains('लकवा') ||
        lower.contains('पक्षाघात')) {
      return true;
    }

    // Severe Bleeding
    if (lower.contains('severe bleeding') ||
        lower.contains('heavy bleeding') ||
        lower.contains('bleeding heavily') ||
        lower.contains('रक्तस्त्राव') ||
        lower.contains('रक्तस्राव')) {
      return true;
    }

    // Loss of Consciousness
    if (lower.contains('loss of consciousness') ||
        lower.contains('passed out') ||
        lower.contains('passing out') ||
        lower.contains('fainted') ||
        lower.contains('fainting') ||
        lower.contains('unconscious') ||
        lower.contains('बेहोश') ||
        lower.contains('भ्रमित')) {
      return true;
    }

    return false;
  }

  /// Fetch the latest prescription for the given patient.
  Future<PrescriptionModel?> _getLatestPrescription(String patientId) async {
    try {
      final snap = await _firestore
          .collection('prescriptions')
          .where('patientId', isEqualTo: patientId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return PrescriptionModel.fromFirestore(snap.docs.first);
    } catch (e) {
      debugPrint('[Firestore] Error getting latest prescription: $e');
      return null;
    }
  }

  /// Fetch the latest diet/wellness plan for the given patient.
  Future<DietWellnessPlan?> _getLatestDietPlan(String patientId) async {
    try {
      final snap = await _firestore
          .collection('diet_wellness_plans')
          .where('patientId', isEqualTo: patientId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      final doc = snap.docs.first;
      return DietWellnessPlan.fromMap(doc.data(), doc.id);
    } catch (e) {
      debugPrint('[Firestore] Error getting latest diet plan: $e');
      return null;
    }
  }

  /// Get AI response and save to Firestore.
  ///
  /// The Firestore history fetch is isolated in its own try/catch block.
  /// If it fails (e.g., missing composite index), Gemini still receives the
  /// user query with empty history rather than skipping to the fallback engine.
  Future<ChatMessage> getAndSaveAIResponse({
    required String sessionId,
    required String userQuery,
    List<ChatMessage>? cachedHistory,
  }) async {
    debugPrint('\n========== [getAndSaveAIResponse] START ==========');
    debugPrint('[getAndSaveAIResponse] sessionId=$sessionId');
    debugPrint(
      '[getAndSaveAIResponse] userQuery="${userQuery.length > 80 ? "${userQuery.substring(0, 80)}..." : userQuery}"',
    );

    final language = detectLanguage(userQuery);
    debugPrint('[getAndSaveAIResponse] Detected language=$language');


    String aiText = '';

    // ── Emergency Detection Check ──
    if (_isEmergency(userQuery)) {
      aiText =
          'This may be a medical emergency. Please contact emergency services or visit the nearest hospital immediately.';
      if (language == 'hi') {
        aiText +=
            '\n\nयह एक आपातकालीन चिकित्सा स्थिति हो सकती है। कृपया तुरंत आपातकालीन सेवाओं से संपर्क करें या नजदीकी अस्पताल जाएं।';
      } else if (language == 'mr') {
        aiText +=
            '\n\nही वैद्यकीय आणीबाणी असू शकते. कृपया त्वरित आपत्कालीन सेवांशी संपर्क साधा किंवा जवळच्या रुग्णालयात जा।';
      }
      debugPrint('[Gemini] Emergency Detected: Returning emergency guidance');
    }

    // ── Step 1: Load conversation history (isolated — never blocks Gemini) ──
    List<ChatMessage> messages = [];

    if (aiText.isEmpty) {
      if (cachedHistory != null && cachedHistory.isNotEmpty) {
        messages = cachedHistory;
        debugPrint(
          '[Firestore] History Loaded: ${messages.length} messages (from cache)',
        );
      } else {
        try {
          final messagesSnapshot = await _firestore
              .collection('chat_messages')
              .where('sessionId', isEqualTo: sessionId)
              .orderBy('timestamp', descending: false)
              .get();

          messages = messagesSnapshot.docs
              .map((doc) => ChatMessage.fromFirestore(doc))
              .toList();

          debugPrint('[Firestore] History Loaded: ${messages.length} messages');
        } catch (firestoreError) {
          // A Firestore index error (or any Firestore failure) must NOT stop
          // Gemini from responding. Continue with empty history.
          debugPrint(
            '[Firestore] History Missing – Using Empty Context | Error: $firestoreError',
          );
          messages = [];
        }
      }
      if (messages.isEmpty) {
        debugPrint('[Firestore] History Missing – Using Empty Context');
      }

      // ── Step 2: Query active prescription or diet context if requested ──
      String? prescriptionContext;
      String? dietContext;

      final lowerQuery = userQuery.toLowerCase();
      final isPrescriptionRequest = lowerQuery.contains('prescription') ||
          lowerQuery.contains('medicine') ||
          lowerQuery.contains('dosage') ||
          lowerQuery.contains('दवा') ||
          lowerQuery.contains('औषध');

      final isDietRequest = lowerQuery.contains('diet') ||
          lowerQuery.contains('meal') ||
          lowerQuery.contains('food') ||
          lowerQuery.contains('nutrition') ||
          lowerQuery.contains('आहार') ||
          lowerQuery.contains('जेवण');

      if (isPrescriptionRequest && _userId != null) {
        final latestPresc = await _getLatestPrescription(_userId!);
        if (latestPresc != null) {
          final medsText = latestPresc.medicines.map((m) {
            final timings = [
              if (m.morning) 'Morning',
              if (m.afternoon) 'Afternoon',
              if (m.night) 'Night',
            ].join(', ');
            return '- Medicine: ${m.name}\n  Dosage: ${m.dosage}\n  Timings: $timings\n  Duration: ${m.days} days\n  Instructions/Notes: ${m.notes ?? 'None'}';
          }).join('\n');

          prescriptionContext = '''
[PATIENT'S ACTIVE PRESCRIPTION FROM DOCTOR]
Doctor: ${latestPresc.doctorName}
Prescription Date: ${latestPresc.createdAt}
Medicines Prescribed:
$medsText
Doctor's General Notes: ${latestPresc.notes}

INSTRUCTIONS FOR AI:
The user is asking you to explain their active prescription.
Read the prescription details above. For each medicine, explain:
1. Its general purpose (what it treats/is commonly used for)
2. Explanation of the dosage and timings
3. General precautions
4. Advise following doctor's instructions exactly.
CRITICAL: Never change, alter, modify, or question the doctor's prescribed dosage or medicines. Only explain them.
''';
          debugPrint('[Firestore] Loaded prescription context for Gemini');
        }
      }

      if (isDietRequest && _userId != null) {
        final latestDiet = await _getLatestDietPlan(_userId!);
        if (latestDiet != null) {
          dietContext = '''
[PATIENT'S ACTIVE DIET & WELLNESS PLAN FROM DOCTOR]
Doctor: ${latestDiet.doctorName}
Plan Created: ${latestDiet.createdAt}
Active Period: ${latestDiet.startDate} to ${latestDiet.endDate}
Meals:
- Breakfast: ${latestDiet.breakfast}
- Lunch: ${latestDiet.lunch}
- Snack: ${latestDiet.snack}
- Dinner: ${latestDiet.dinner}
Water Intake Goal: ${latestDiet.waterIntake}
Calories Goal: ${latestDiet.calories ?? 'Not specified'}
Special Instructions: ${latestDiet.specialInstructions}
Doctor Notes: ${latestDiet.doctorNotes}

INSTRUCTIONS FOR AI:
The user is asking you to explain their diet/wellness plan.
Read the plan details above. Explain:
1. The meals (breakfast, lunch, snack, dinner) and their contents
2. Recommended foods and their health benefits
3. Foods to avoid (if any) or general healthy restrictions
4. Water and calorie goals
5. Lifestyle advice or special instructions from the doctor
CRITICAL: Never modify, replace, or contradict the doctor's recommendations. Only explain and support them.
''';
          debugPrint('[Firestore] Loaded diet plan context for Gemini');
        }
      }

      // ── Step 3: Try Gemini (always, regardless of history status) ──
      try {
        debugPrint('[Gemini] Request Sent');
        final String? geminiResponse = await _aiService.generateAIResponse(
          userQuery,
          messages,
          prescriptionContext: prescriptionContext,
          dietContext: dietContext,
        );

        if (geminiResponse != null && geminiResponse.isNotEmpty) {
          aiText = geminiResponse;
          debugPrint('[Gemini] Response Received (${aiText.length} chars)');
        } else {
          // Gemini returned null/empty
          aiText = 'Sorry, I am unable to respond right now. Please try again.';
        }
      } catch (aiError) {
        debugPrint('[Gemini] Error: $aiError');
        aiText = 'Sorry, I am unable to respond right now. Please try again.';
      }
    }

    if (aiText.isEmpty) {
      aiText = 'Sorry, I am unable to respond right now. Please try again.';
    }

    debugPrint(
      '[getAndSaveAIResponse] Final response (${aiText.length} chars): "${aiText.length > 100 ? "${aiText.substring(0, 100)}..." : aiText}"',
    );

    final message = ChatMessage(
      id: _firestore.collection('chat_messages').doc().id,
      sessionId: sessionId,
      userId: _userId ?? 'local_user',
      text: aiText,
      sender: MessageSender.assistant,
      timestamp: DateTime.now(),
      isLocalKnowledge: true,
      messageType: 'text',
      language: language,
    );

    try {
      if (_userId != null) {
        await saveMessage(message);
        debugPrint('[Gemini] Saved to Firestore');
      }
    } catch (e) {
      debugPrint('[Firestore] Error saving AI message: $e');
      // Do not throw — return the message so it still displays locally
    }

    debugPrint('========== [getAndSaveAIResponse] END ==========\n');
    return message;
  }
    


  /// Delete a chat session and its messages
  Future<void> deleteChatSession(String sessionId) async {
    if (_userId == null) throw Exception('User not authenticated');
    
    // Delete all messages in the session
    final messagesSnapshot = await _firestore
        .collection('chat_messages')
        .where('sessionId', isEqualTo: sessionId)
        .where('userId', isEqualTo: _userId)
        .get();
    
    final batch = _firestore.batch();
    for (final doc in messagesSnapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    
    // Delete the session
    await _firestore.collection('chat_sessions').doc(sessionId).delete();
  }

  /// Update session title based on first message
  Future<void> updateSessionTitle(String sessionId, String firstMessage) async {
    final title = firstMessage.length > 50 
        ? '${firstMessage.substring(0, 47)}...' 
        : firstMessage;
    
    await _firestore.collection('chat_sessions').doc(sessionId).update({
      'title': title,
    });
  }

  String createMessageId() {
    return _firestore.collection('chat_messages').doc().id;
  }
}

