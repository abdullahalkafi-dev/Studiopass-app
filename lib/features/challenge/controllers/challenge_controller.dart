import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import '../models/challenge_model.dart';

enum ChallengeListFilter { all, active, upcoming, past }

class ChallengeController extends GetxController {
  static const List<ChallengeListFilter> filterTabs = [
    ChallengeListFilter.all,
    ChallengeListFilter.active,
    ChallengeListFilter.upcoming,
    ChallengeListFilter.past,
  ];

  final challenges = <ChallengeModel>[].obs;
  final isLoading = false.obs;
  final currentChallenge = Rxn<ChallengeModel>();
  final selectedAnswers = <int, int>{}.obs; // questionIndex -> selectedOption
  final isSubmitting = false.obs;
  final creditBalance = Rxn<int>();

  final listFilter = ChallengeListFilter.all.obs;
  late final PageController listPageController;

  /// My participations (Profile → My Challenges)
  final myParticipations = <Map<String, dynamic>>[].obs;
  final isLoadingMine = false.obs;

  @override
  void onInit() {
    super.onInit();
    listPageController = PageController(initialPage: 0);
  }

  @override
  void onClose() {
    listPageController.dispose();
    super.onClose();
  }

  int filterToPage(ChallengeListFilter filter) {
    final idx = filterTabs.indexOf(filter);
    return idx < 0 ? 0 : idx;
  }

  ChallengeListFilter pageToFilter(int page) {
    if (page < 0 || page >= filterTabs.length) return ChallengeListFilter.all;
    return filterTabs[page];
  }

  void setListFilter(ChallengeListFilter filter) {
    listFilter.value = filter;
    final target = filterToPage(filter);
    if (listPageController.hasClients &&
        listPageController.page?.round() != target) {
      listPageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    }
  }

  void onListPageChanged(int page) {
    listFilter.value = pageToFilter(page);
  }

  List<ChallengeModel> challengesForFilter(ChallengeListFilter filter) {
    switch (filter) {
      case ChallengeListFilter.active:
        return challenges.where((c) => c.status == 'active').toList();
      case ChallengeListFilter.upcoming:
        return challenges.where((c) => c.status == 'scheduled').toList();
      case ChallengeListFilter.past:
        return challenges
            .where((c) => c.status == 'completed' || c.status == 'cancelled')
            .toList();
      case ChallengeListFilter.all:
        return challenges.toList();
    }
  }

  List<ChallengeModel> get filteredChallenges =>
      challengesForFilter(listFilter.value);

  int get questionCount => currentChallenge.value?.questions.length ?? 0;

  bool answersCoverAllQuestions() {
    final count = questionCount;
    if (count == 0) return selectedAnswers.isNotEmpty;
    for (var i = 0; i < count; i++) {
      if (!selectedAnswers.containsKey(i)) return false;
    }
    return true;
  }

  Future<void> fetchChallenges(String stationId) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get(
        '${ApiEndpoints.challenges}?station=$stationId&limit=50',
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = data is Map ? (data['data'] as List? ?? []) : [];
        challenges.value = list.map((e) => ChallengeModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Error fetching challenges: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<int?> fetchCreditBalance() async {
    try {
      final response = await ApiService.get(ApiEndpoints.creditBalance);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final bal =
            data is Map ? (data['data'] is Map ? data['data']['balance'] : null) : null;
        if (bal is num) {
          final value = bal.toInt();
          creditBalance.value = value;
          return value;
        }
      }
    } catch (e) {
      debugPrint('Error fetching credit balance: $e');
    }
    return creditBalance.value;
  }

  Future<void> fetchMyParticipations({bool refresh = false}) async {
    if (!refresh && myParticipations.isNotEmpty) return;
    isLoadingMine.value = true;
    try {
      final response = await ApiService.get(ApiEndpoints.myChallengeParticipations);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = data is Map ? (data['data'] as List? ?? []) : [];
        myParticipations.value = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching my participations: $e');
    } finally {
      isLoadingMine.value = false;
    }
  }

  Future<void> fetchChallengeById(String challengeId) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get(ApiEndpoints.challengeById(challengeId));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is Map && data['data'] != null) {
          currentChallenge.value = ChallengeModel.fromJson(data['data']);
          selectedAnswers.clear();
        }
      }
    } catch (e) {
      debugPrint('Error fetching challenge: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void selectAnswer(int questionIndex, int optionIndex) {
    selectedAnswers[questionIndex] = optionIndex;
  }

  /// Keep channel list in sync after a successful participate (no full reload required).
  void markChallengeParticipated(String challengeId) {
    final idx = challenges.indexWhere((c) => c.id == challengeId);
    if (idx < 0) return;
    final current = challenges[idx];
    challenges[idx] = current.copyWith(
      hasParticipated: true,
      totalParticipants: current.totalParticipants + (current.hasParticipated ? 0 : 1),
    );
    challenges.refresh();
  }

  void clearPlayProgress() {
    selectedAnswers.clear();
  }

  Future<Map<String, dynamic>?> submitChallenge(String challengeId, int timeTaken) async {
    final count = questionCount;
    if (count > 0 && !answersCoverAllQuestions()) {
      _lastError = 'Please answer all questions before submitting.';
      return null;
    }
    if (selectedAnswers.isEmpty) return null;

    isSubmitting.value = true;
    try {
      final answers = selectedAnswers.entries
          .map((e) => {'questionIndex': e.key, 'selectedOption': e.value})
          .toList();

      final response = await ApiService.post(
        ApiEndpoints.challengeParticipate(challengeId),
        {
          'answers': answers,
          'timeTaken': timeTaken,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        markChallengeParticipated(challengeId);
        unawaited(fetchCreditBalance());
        return data is Map ? data['data'] : null;
      }

      String errorMessage = 'Failed to submit challenge';
      try {
        final errorData = json.decode(response.body);
        if (errorData is Map) {
          errorMessage = errorData['message'] ?? errorData['error'] ?? errorMessage;
        }
      } catch (_) {}

      _lastError = errorMessage;
      return null;
    } catch (e) {
      _lastError = 'Network error. Please check your connection.';
      debugPrint('Error submitting challenge: $e');
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }

  String _lastError = '';
  String get lastError => _lastError;
  void clearError() => _lastError = '';

  Future<Map<String, dynamic>?> fetchChallengeResult(String challengeId) async {
    try {
      final response = await ApiService.get(ApiEndpoints.challengeResult(challengeId));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data is Map ? data['data'] : null;
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching challenge result: $e');
      return null;
    }
  }
}
