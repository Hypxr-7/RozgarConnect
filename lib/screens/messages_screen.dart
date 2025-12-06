import 'package:flutter/material.dart';
import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/screens/chat_screen.dart';
import 'package:rozgar_connect/services/chat_service.dart';

class MessagesScreen extends StatelessWidget {
  final UserModel currentUser;

  MessagesScreen({super.key, required this.currentUser});

  final ChatService _chatService = ChatService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Chats'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: StreamBuilder(
        stream: _chatService.streamChatsForUser(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading chats: ${snapshot.error}'),
            );
          }

          final chats = snapshot.data as List<ChatSummary>? ?? [];

          if (chats.isEmpty) {
            return const Center(
              child: Text('No chats yet.'),
            );
          }

          return ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              final subtitle = chat.jobTitle ?? chat.lastMessage ?? '';

              return ListTile(
                leading: CircleAvatar(
                  child: Text(
                    chat.otherUserName.isNotEmpty
                        ? chat.otherUserName[0].toUpperCase()
                        : '?',
                  ),
                ),
                title: Text(chat.otherUserName),
                subtitle: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: chat.updatedAt != null
                    ? Text(
                  _formatTime(chat.updatedAt!),
                  style: const TextStyle(fontSize: 11),
                )
                    : null,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        currentUser: currentUser,
                        otherUserId: chat.otherUserId,
                        otherUserName: chat.otherUserName,
                        jobId: chat.jobId,
                        jobTitle: chat.jobTitle,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  String _formatTime(DateTime dt) {
    // super simple time formatting
    final now = DateTime.now();
    if (dt.year == now.year &&
        dt.month == now.month &&
        dt.day == now.day) {
      // today → show hour:minute
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }
}
