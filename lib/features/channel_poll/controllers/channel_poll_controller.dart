import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import '../models/channel_poll_model.dart';

class ChannelPollController extends GetxController {
  final polls = <ChannelPollModel>[].obs;
  final isLoading = false.obs;
  final isVoting = false.obs;
  final currentPoll = Rxn<ChannelPollModel>();
  final pollResults = <dynamic>[].obs;
  final userVotes = <dynamic>[].obs;

  Future<void> fetchPolls(String stationId) async {
    isLoading.value = true;
    polls.clear();
    try {
      final endpoint = stationId.isNotEmpty
          ? '${ApiEndpoints.channelPolls}/station/$stationId'
          : ApiEndpoints.channelPolls;
      final response = await ApiService.get(endpoint);
      if (response != null && response.statusCode == 200) {
        final data = json.decode(response.body);
        List rawList = [];
        if (data is Map) {
          final dataField = data['data'];
          if (dataField is List) {
            rawList = dataField;
          } else if (dataField is Map && dataField['polls'] is List) {
            rawList = dataField['polls'];
          }
        }
        polls.value = rawList.map((e) => ChannelPollModel.fromJson(e)).toList();
      }
    } catch (e) {
      print('Error fetching channel polls: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchPollById(String pollId) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get(ApiEndpoints.channelPollById(pollId));
      if (response != null && response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is Map && data['data'] != null) {
          currentPoll.value = ChannelPollModel.fromJson(data['data']);
        }
      }
    } catch (e) {
      print('Error fetching channel poll: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> votePoll(String pollId, int categoryIndex, int nomineeIndex) async {
    if (isVoting.value) return false;
    isVoting.value = true;
    try {
      final response = await ApiService.post(
        ApiEndpoints.channelPollVote(pollId),
        {
          'categoryIndex': categoryIndex,
          'nomineeIndex': nomineeIndex,
        },
      );

      if (response != null && response.statusCode == 200) {
        return true;
      } else {
        String msg = 'Failed to submit vote';
        if (response != null && response.body.isNotEmpty) {
          try {
            final data = json.decode(response.body);
            msg = data['message'] ?? msg;
          } catch (_) {}
        }
        Get.snackbar(
          'Vote Failed',
          msg,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return false;
      }
    } catch (e) {
      debugPrint('Error voting: $e');
      Get.snackbar(
        'Vote Error',
        'An unexpected error occurred while submitting your vote.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    } finally {
      isVoting.value = false;
    }
  }

  Future<void> fetchPollResults(String pollId) async {
    try {
      final response = await ApiService.get(ApiEndpoints.channelPollResults(pollId));
      if (response != null && response.statusCode == 200) {
        final data = json.decode(response.body);
        final resultData = data is Map ? data['data'] : null;
        if (resultData != null) {
          pollResults.value = resultData['results'] as List? ?? [];
          userVotes.value = resultData['userVotes'] as List? ?? [];
        }
      }
    } catch (e) {
      print('Error fetching poll results: $e');
    }
  }
}
