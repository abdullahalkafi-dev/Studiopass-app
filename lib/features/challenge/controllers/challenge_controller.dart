import 'dart:convert';
import 'package:get/get.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import '../models/challenge_model.dart';

class ChallengeController extends GetxController {
  final challenges = <ChallengeModel>[].obs;
  final isLoading = false.obs;
  final currentChallenge = Rxn<ChallengeModel>();
  final selectedAnswers = <int, int>{}.obs; // questionIndex -> selectedOption
  final isSubmitting = false.obs;

  Future<void> fetchChallenges(String stationId) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get('${ApiEndpoints.challenges}?station=$stationId');
      if (response != null && response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = data is Map ? (data['data'] as List? ?? []) : [];
        challenges.value = list.map((e) => ChallengeModel.fromJson(e)).toList();
      }
    } catch (e) {
      print('Error fetching challenges: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchChallengeById(String challengeId) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get(ApiEndpoints.challengeById(challengeId));
      if (response != null && response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is Map && data['data'] != null) {
          currentChallenge.value = ChallengeModel.fromJson(data['data']);
          selectedAnswers.clear();
        }
      }
    } catch (e) {
      print('Error fetching challenge: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void selectAnswer(int questionIndex, int optionIndex) {
    selectedAnswers[questionIndex] = optionIndex;
  }

  Future<Map<String, dynamic>?> submitChallenge(String challengeId, int timeTaken) async {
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

      if (response != null && response.statusCode == 200) {
        final data = json.decode(response.body);
        return data is Map ? data['data'] : null;
      }
      return null;
    } catch (e) {
      print('Error submitting challenge: $e');
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Map<String, dynamic>?> fetchChallengeResult(String challengeId) async {
    try {
      final response = await ApiService.get(ApiEndpoints.challengeResult(challengeId));
      if (response != null && response.statusCode == 200) {
        final data = json.decode(response.body);
        return data is Map ? data['data'] : null;
      }
      return null;
    } catch (e) {
      print('Error fetching challenge result: $e');
      return null;
    }
  }
}
