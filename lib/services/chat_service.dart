import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rozgar_connect/models/message_model.dart';
import 'package:rozgar_connect/models/user_model.dart';

/// A light-weight summary of a chat, used for the "My Chats" list.
class ChatSummary {
  final String chatId;
  final String otherUserId;
  final String otherUserName;
  final String? lastMessage;
  final DateTime? updatedAt;
  final String? jobId;
  final String? jobTitle;

  ChatSummary({
    required this.chatId,
    required this.otherUserId,
    required this.otherUserName,
    this.lastMessage,
    this.updatedAt,
    this.jobId,
    this.jobTitle,
  });

  factory ChatSummary.fromDocument(DocumentSnapshot doc, String currentUserId) {
    final data = doc.data() as Map<String, dynamic>;

    final user1Id = data['user1Id'] as String?;
    final user2Id = data['user2Id'] as String?;
    final user1Name = data['user1Name'] as String? ?? 'User';
    final user2Name = data['user2Name'] as String? ?? 'User';

    // Decide which side is "other user"
    bool isUser1 = user1Id == currentUserId;
    final otherId = isUser1 ? (user2Id ?? '') : (user1Id ?? '');
    final otherName = isUser1 ? user2Name : user1Name;

    // updatedAt can be Timestamp or null
    final rawUpdatedAt = data['updatedAt'];
    DateTime? updatedAt;
    if (rawUpdatedAt is Timestamp) {
      updatedAt = rawUpdatedAt.toDate();
    } else if (rawUpdatedAt is String) {
      updatedAt = DateTime.tryParse(rawUpdatedAt);
    }

    return ChatSummary(
      chatId: doc.id,
      otherUserId: otherId,
      otherUserName: otherName ?? 'User',
      lastMessage: data['lastMessage'] as String?,
      updatedAt: updatedAt,
      jobId: data['jobId'] as String?,
      jobTitle: data['jobTitle'] as String?,
    );
  }
}

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _chatsCollection = 'chats';

  // One chat per pair of users (order-independent)
  String _chatIdForUsers(String uid1, String uid2) {
    final ids = [uid1, uid2]..sort();
    return ids.join('_');
  }

  /// Stream all chats that include this user, newest first.
  Stream<List<ChatSummary>> streamChatsForUser(String userId) {
    return _firestore
        .collection(_chatsCollection)
        .where('userIds', arrayContains: userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map((doc) => ChatSummary.fromDocument(doc, userId))
          .toList(),
    );
    // NOTE: If Firestore throws an index error here, use the URL in the
    // error message to create the required composite index once.
  }

  /// Stream messages between two users (oldest → newest)
  Stream<List<MessageModel>> streamMessages({
    required String userId1,
    required String userId2,
  }) {
    final chatId = _chatIdForUsers(userId1, userId2);

    return _firestore
        .collection(_chatsCollection)
        .doc(chatId)
        .collection('messages')
        .orderBy('sentAt')
        .snapshots()
        .map(
          (snapshot) =>
          snapshot.docs.map(MessageModel.fromDocument).toList(),
    );
  }

  /// Send a message from `sender` to `otherUserId`.
  /// jobId/jobTitle are optional, only used when chat is opened from a job.
  Future<void> sendMessage({
    required UserModel sender,
    required String otherUserId,
    required String otherUserName,
    required String text,
    String? jobId,
    String? jobTitle,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final chatId = _chatIdForUsers(sender.uid, otherUserId);
    final chatRef = _firestore.collection(_chatsCollection).doc(chatId);

    // upsert chat metadata (for "My Chats" list)
    await chatRef.set({
      'userIds': [sender.uid, otherUserId],
      'user1Id': sender.uid,
      'user1Name': '${sender.firstName} ${sender.lastName}',
      'user2Id': otherUserId,
      'user2Name': otherUserName,
      'lastMessage': trimmed,
      'lastSenderId': sender.uid,
      'lastSenderName': '${sender.firstName} ${sender.lastName}',
      'updatedAt': FieldValue.serverTimestamp(),
      if (jobId != null) 'jobId': jobId,
      if (jobTitle != null) 'jobTitle': jobTitle,
    }, SetOptions(merge: true));

    final msgRef = chatRef.collection('messages').doc();

    final message = MessageModel(
      id: msgRef.id,
      senderId: sender.uid,
      senderName: '${sender.firstName} ${sender.lastName}',
      text: trimmed,
    );

    final data = message.toMap();
    data['id'] = msgRef.id;

    await msgRef.set(data);
  }
}
