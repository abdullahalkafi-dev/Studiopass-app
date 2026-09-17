import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/models/poll_model.dart';
import 'package:studiopass/core/services/api_service.dart';

class PollController extends GetxController {
  var polls = <PollModel>[].obs;
  var isLoading = false.obs;
  var selectedPoll = Rxn<PollModel>();
  var currentPage = 1;
  var hasMore = true.obs;
  var totalPolls = 0.obs;
  var votedPollIds = <String>[].obs;
  var activeFilter = 'all'.obs; // 'all', 'active', 'completed'
  var isVoting = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchPolls();
  }

  List<PollModel> get filteredPolls {
    var result = polls.where((p) {
      // Filter expired polls out of active
      if (p.isExpired && p.isActive) return false;
      return true;
    }).toList();

    // Sort: active first, then by date
    result.sort((a, b) {
      if (a.isActive && !b.isActive) return -1;
      if (!a.isActive && b.isActive) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });

    // Apply tab filter
    if (activeFilter.value == 'active') {
      result = result.where((p) => p.isActive && !p.isExpired).toList();
    } else if (activeFilter.value == 'completed') {
      result = result.where((p) => p.isCompleted || p.isExpired).toList();
    }

    return result;
  }

  int get activeCount => polls.where((p) => p.isActive && !p.isExpired).length;
  int get completedCount => polls.where((p) => p.isCompleted || p.isExpired).length;

  Future<void> fetchPolls({String? stationId, String? status}) async {
    isLoading.value = true;
    try {
      final params = <String, String>{
        'page': '$currentPage',
        'limit': '20',
      };
      if (stationId != null) params['station'] = stationId;
      if (status != null) params['status'] = status;

      final queryString = params.entries.map((e) => '${e.key}=${e.value}').join('&');
      final response = await ApiService.get('${ApiEndpoints.polls}?$queryString');
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = result['data'];
        if (data is List) {
          final newPolls = data
              .map((e) => PollModel.fromJson(e as Map<String, dynamic>))
              .toList();
          if (currentPage == 1) {
            polls.value = newPolls;
          } else {
            polls.addAll(newPolls);
          }
          hasMore.value = newPolls.length >= 20;
          totalPolls.value = result['meta']?['total'] ?? polls.length;

          // Sync votedPollIds from backend isVotedByMe field
          for (var poll in newPolls) {
            if (poll.isVotedByMe && !votedPollIds.contains(poll.id)) {
              votedPollIds.add(poll.id);
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching polls: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMorePolls({String? stationId, String? status}) async {
    if (isLoading.value || !hasMore.value) return;
    currentPage++;
    await fetchPolls(stationId: stationId, status: status);
  }

  Future<void> refreshPolls({String? stationId, String? status}) async {
    currentPage = 1;
    hasMore.value = true;
    polls.clear();
    await fetchPolls(stationId: stationId, status: status);
  }

  Future<void> fetchPollById(String id) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get('${ApiEndpoints.polls}/$id');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final poll = PollModel.fromJson(result['data']);
        selectedPoll.value = poll;

        // Sync votedPollIds from backend isVotedByMe field
        if (poll.isVotedByMe && !votedPollIds.contains(poll.id)) {
          votedPollIds.add(poll.id);
        }
      }
    } catch (e) {
      debugPrint('Error fetching poll: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> votePoll(String pollId, int optionIndex) async {
    // Already voted locally
    if (votedPollIds.contains(pollId)) {
      Get.snackbar(
        'Already Voted',
        'You have already cast your vote in this poll.',
        backgroundColor: Colors.orange[100],
        colorText: Colors.orange[900],
      );
      return;
    }
    if (isVoting.value) return;

    isVoting.value = true;
    final idxInList = polls.indexWhere((p) => p.id == pollId);
    final poll = selectedPoll.value ??
        (idxInList != -1 ? polls[idxInList] : null);
    if (poll == null) {
      isVoting.value = false;
      return;
    }

    // Optimistic: mark voted + bump option immediately
    votedPollIds.add(pollId);
    try {
      final optimistic = poll.copyWith(
        isVotedByMe: true,
        selectedOptionIndex: optionIndex,
        options: [
          for (int i = 0; i < poll.options.length; i++)
            i == optionIndex
                ? poll.options[i].copyWith(votes: poll.options[i].votes + 1)
                : poll.options[i],
        ],
      );
      selectedPoll.value = optimistic;
      final idx = polls.indexWhere((p) => p.id == pollId);
      if (idx != -1) polls[idx] = optimistic;
    } catch (_) {}

    try {
      final response = await ApiService.post(
        '${ApiEndpoints.polls}/$pollId/vote',
        {'optionIndex': optionIndex},
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final serverPoll = PollModel.fromJson(result['data']);
        // Preserve local vote highlight if API omits user-vote fields
        final merged = serverPoll.copyWith(
          isVotedByMe: true,
          selectedOptionIndex: optionIndex,
        );
        selectedPoll.value = merged;
        final idx = polls.indexWhere((p) => p.id == pollId);
        if (idx != -1) {
          polls[idx] = merged;
        }
        Get.snackbar(
          'Vote Recorded',
          'Your vote has been counted!',
          backgroundColor: Colors.green[100],
          colorText: Colors.green[900],
        );
      }
    } catch (e) {
      debugPrint('Error voting: $e');
      final msg = e.toString();
      if (msg.contains('409') || msg.contains('already voted')) {
        // Keep optimistic state
      } else {
        // Revert optimistic
        votedPollIds.remove(pollId);
        try {
          selectedPoll.value = poll;
          final idx = polls.indexWhere((p) => p.id == pollId);
          if (idx != -1) polls[idx] = poll;
        } catch (_) {}
        Get.snackbar(
          'Error',
          'Failed to record vote. Please try again.',
        );
      }
    } finally {
      isVoting.value = false;
    }
  }
}
