import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/features/support/models/support_model.dart';

class SupportService {
  Future<SupportConversation?> getActiveConversation() async {
    try {
      final response = await ApiService.get('/support/conversations/active');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['data'] != null) {
          return SupportConversation.fromJson(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[SupportService] Error getting active conversation: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> createConversation(String initialMessage) async {
    try {
      final response = await ApiService.post('/support/conversations', {
        'message': initialMessage,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        if (body['data'] != null) {
          final convJson = body['data']['conversation'];
          final msgJson = body['data']['firstMessage'];
          return {
            'conversation': SupportConversation.fromJson(convJson),
            'firstMessage': SupportMessage.fromJson(msgJson),
          };
        }
      }
    } catch (e) {
      debugPrint('[SupportService] Error creating conversation: $e');
    }
    return null;
  }

  Future<List<SupportMessage>> getMessages(String conversationId) async {
    try {
      final response = await ApiService.get('/support/conversations/$conversationId/messages');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['data'] != null && body['data']['messages'] != null) {
          final List raw = body['data']['messages'];
          return raw.map((item) => SupportMessage.fromJson(item)).toList();
        }
      }
    } catch (e) {
      debugPrint('[SupportService] Error getting messages: $e');
    }
    return [];
  }

  Future<({SupportConversation? conversation, List<SupportMessage> messages})>
      getConversationWithMessages(String conversationId) async {
    try {
      final response = await ApiService.get('/support/conversations/$conversationId/messages');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['data'] != null) {
          final data = body['data'] as Map<String, dynamic>;
          final convJson = data['conversation'];
          final List raw = data['messages'] is List ? data['messages'] : [];
          return (
            conversation: convJson != null
                ? SupportConversation.fromJson(Map<String, dynamic>.from(convJson))
                : null,
            messages: raw
                .map((item) => SupportMessage.fromJson(Map<String, dynamic>.from(item)))
                .toList(),
          );
        }
      }
    } catch (e) {
      debugPrint('[SupportService] Error getting conversation messages: $e');
    }
    return (conversation: null, messages: <SupportMessage>[]);
  }

  Future<SupportMessage?> sendMessage(String conversationId, String message, {dynamic imageFile}) async {
    try {
      final response = imageFile != null
          ? await ApiService.uploadFile(
              '/support/conversations/$conversationId/messages',
              imageFile,
              fieldName: 'image',
              fields: {'message': message},
            )
          : await ApiService.post('/support/conversations/$conversationId/messages', {
              'message': message,
            });

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        if (body['data'] != null) {
          return SupportMessage.fromJson(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[SupportService] Error sending message: $e');
    }
    return null;
  }
}
