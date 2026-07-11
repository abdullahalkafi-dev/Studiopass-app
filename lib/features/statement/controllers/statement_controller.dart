import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/models/statement_model.dart';
import 'package:studiopass/core/services/api_service.dart';

class StatementController extends GetxController {
  var statements = <StatementModel>[].obs;
  var isLoading = false.obs;
  var selectedStatement = Rxn<StatementModel>();
  var currentPage = 1;
  var hasMore = true.obs;
  var totalStatements = 0.obs;

  // KPIs
  var totalInteractions = 0.obs;
  var totalMessages = 0.obs;
  var totalCalls = 0.obs;
  var totalRevenue = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchStatements();
    fetchKPIs();
  }

  Future<void> fetchStatements({
    String? station,
    String? country,
    String? type,
    String? search,
  }) async {
    isLoading.value = true;
    try {
      final params = <String, String>{
        'page': '$currentPage',
        'limit': '20',
      };
      if (station != null) params['station'] = station;
      if (country != null) params['country'] = country;
      if (type != null) params['type'] = type;
      if (search != null) params['search'] = search;

      final queryString = params.entries.map((e) => '${e.key}=${e.value}').join('&');
      final response = await ApiService.get('${ApiEndpoints.statements}?$queryString');
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = result['data'];
        if (data is List) {
          final newStatements = data
              .map((e) => StatementModel.fromJson(e as Map<String, dynamic>))
              .toList();
          if (currentPage == 1) {
            statements.value = newStatements;
          } else {
            statements.addAll(newStatements);
          }
          hasMore.value = newStatements.length >= 20;
          totalStatements.value = result['meta']?['total'] ?? statements.length;
        }
      }
    } catch (e) {
      debugPrint('Error fetching statements: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMoreStatements({String? station, String? type}) async {
    if (isLoading.value || !hasMore.value) return;
    currentPage++;
    await fetchStatements(station: station, type: type);
  }

  Future<void> refreshStatements({String? station, String? type}) async {
    currentPage = 1;
    hasMore.value = true;
    await fetchStatements(station: station, type: type);
  }

  Future<void> fetchStatementById(String id) async {
    isLoading.value = true;
    try {
      final response = await ApiService.get('${ApiEndpoints.statements}/$id');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        selectedStatement.value = StatementModel.fromJson(result['data']);
      }
    } catch (e) {
      debugPrint('Error fetching statement: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchKPIs({String? station}) async {
    try {
      final params = <String, String>{};
      if (station != null) params['station'] = station;

      final queryString = params.isNotEmpty
          ? params.entries.map((e) => '${e.key}=${e.value}').join('&')
          : '';
      final url = queryString.isNotEmpty
          ? '${ApiEndpoints.statementKPIs}?$queryString'
          : ApiEndpoints.statementKPIs;
      final response = await ApiService.get(url);
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final data = result['data'];
        totalInteractions.value = data['totalInteractions'] ?? 0;
        totalMessages.value = data['totalMessages'] ?? 0;
        totalCalls.value = data['totalCalls'] ?? 0;
        totalRevenue.value = (data['totalRevenue'] ?? 0).toDouble();
      }
    } catch (e) {
      debugPrint('Error fetching KPIs: $e');
    }
  }
}
