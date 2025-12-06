import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime sentAt;

  MessageModel({
    this.id = '',
    required this.senderId,
    required this.senderName,
    required this.text,
    DateTime? sentAt,
  }) : sentAt = sentAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'sentAt': Timestamp.fromDate(sentAt),
    };
  }

  factory MessageModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawSentAt = data['sentAt'];

    DateTime sentAt;
    if (rawSentAt is Timestamp) {
      sentAt = rawSentAt.toDate();
    } else if (rawSentAt is String) {
      sentAt = DateTime.tryParse(rawSentAt) ?? DateTime.now();
    } else {
      sentAt = DateTime.now();
    }

    return MessageModel(
      id: doc.id,
      senderId: data['senderId'] as String,
      senderName: data['senderName'] as String,
      text: data['text'] as String,
      sentAt: sentAt,
    );
  }
}
