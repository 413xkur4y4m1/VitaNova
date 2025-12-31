//lib/services/chat_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rxdart/rxdart.dart';

enum MessageType { text, image }

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final bool isRead;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.type,
    required this.timestamp,
    required this.isRead,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return ChatMessage(
      id: doc.id,
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      content: data['content'] ?? '',
      type: data['type'] == 'image' ? MessageType.image : MessageType.text,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      isRead: data['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'type': type == MessageType.image ? 'image' : 'text',
      'timestamp': Timestamp.fromDate(timestamp),
      'isRead': isRead,
    };
  }
}

class ChatRoom {
  final String id;
  final String patientId;
  final String patientName;
  final String nurseId;
  final String nurseName;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final DateTime createdAt;

  ChatRoom({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.nurseId,
    required this.nurseName,
    this.lastMessage,
    this.lastMessageTime,
    required this.unreadCount,
    required this.createdAt,
  });

  factory ChatRoom.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return ChatRoom(
      id: doc.id,
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      nurseId: data['nurseId'] ?? '',
      nurseName: data['nurseName'] ?? '',
      lastMessage: data['lastMessage'],
      lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate(),
      unreadCount: data['unreadCount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'nurseId': nurseId,
      'nurseName': nurseName,
      'lastMessage': lastMessage,
      'lastMessageTime':
          lastMessageTime != null ? Timestamp.fromDate(lastMessageTime!) : null,
      'unreadCount': unreadCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Crear o obtener chat room
  Future<String> getOrCreateChatRoom({
    required String nurseId,
    required String nurseName,
    required String patientId,
    required String patientName,
  }) async {
    try {
      // Generar ID consistente (siempre el mismo orden)
      final chatId = _generateChatId(patientId, nurseId);

      // Verificar si existe
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();

      if (!chatDoc.exists) {
        // Crear nuevo chat
        await _firestore.collection('chats').doc(chatId).set({
          'patientId': patientId,
          'patientName': patientName,
          'nurseId': nurseId,
          'nurseName': nurseName,
          'lastMessage': null,
          'lastMessageTime': null,
          'unreadCount': 0,
          'createdAt': FieldValue.serverTimestamp(),
          // Agregar array con ambos IDs para facilitar consultas
          'participants': [patientId, nurseId],
        });
      }

      return chatId;
    } catch (e) {
      print('Error creating chat room: $e');
      rethrow;
    }
  }

  /// Generar ID único para chat (siempre el mismo orden)
  String _generateChatId(String userId1, String userId2) {
    List<String> ids = [userId1, userId2];
    ids.sort(); // Ordenar alfabéticamente
    return '${ids[0]}_${ids[1]}';
  }

  /// Enviar mensaje de texto
  Future<void> sendMessage({
    required String chatId,
    required String content,
    required String senderName,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Agregar mensaje a la subcolección
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add({
        'senderId': userId,
        'senderName': senderName,
        'content': content,
        'type': 'text',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // Actualizar último mensaje en el chat room
      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': content,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount': FieldValue.increment(1),
      });
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  /// Enviar imagen
  Future<void> sendImage({
    required String chatId,
    required String imageUrl,
    required String senderName,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add({
        'senderId': userId,
        'senderName': senderName,
        'content': imageUrl,
        'type': 'image',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      await _firestore.collection('chats').doc(chatId).update({
        'lastMessage': '📷 Imagen',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unreadCount': FieldValue.increment(1),
      });
    } catch (e) {
      print('Error sending image: $e');
      rethrow;
    }
  }

  /// Stream de mensajes
  Stream<List<ChatMessage>> getMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(100) // Limitar para mejor rendimiento
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ChatMessage.fromFirestore(doc))
          .toList();
    });
  }

  /// Stream de chats del usuario actual (CORREGIDO - sin índices compuestos)
  Stream<List<ChatRoom>> getUserChats() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value([]);

    // Usar array-contains en lugar de dos where separados
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatRoom.fromFirestore(doc)).toList();
    });
  }

  /// Marcar mensajes como leídos
  Future<void> markMessagesAsRead(String chatId, String currentUserId) async {
    try {
      // Obtener mensajes no leídos del otro usuario
      final messagesSnapshot = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('isRead', isEqualTo: false)
          .where('senderId', isNotEqualTo: currentUserId)
          .get();

      // Actualizar cada mensaje
      final batch = _firestore.batch();
      for (var doc in messagesSnapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();

      // Reset unread count
      await _firestore.collection('chats').doc(chatId).update({
        'unreadCount': 0,
      });
    } catch (e) {
      print('Error marking messages as read: $e');
    }
  }

  /// Eliminar chat
  Future<void> deleteChat(String chatId) async {
    try {
      // Eliminar todos los mensajes
      final messagesSnapshot = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get();

      final batch = _firestore.batch();
      for (var doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      // Eliminar el chat room
      await _firestore.collection('chats').doc(chatId).delete();
    } catch (e) {
      print('Error deleting chat: $e');
      rethrow;
    }
  }

  /// Buscar en mensajes
  Future<List<ChatMessage>> searchMessages(String chatId, String query) async {
    try {
      final snapshot = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('type', isEqualTo: 'text')
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();

      return snapshot.docs
          .map((doc) => ChatMessage.fromFirestore(doc))
          .where((message) =>
              message.content.toLowerCase().contains(query.toLowerCase()))
          .toList();
    } catch (e) {
      print('Error searching messages: $e');
      return [];
    }
  }

  /// Obtener cantidad de chats no leídos (CORREGIDO)
  Stream<int> getUnreadChatsCount() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value(0);

    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .where('unreadCount', isGreaterThan: 0)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }
}
