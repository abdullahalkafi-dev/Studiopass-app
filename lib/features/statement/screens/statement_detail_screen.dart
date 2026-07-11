import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/features/statement/controllers/statement_controller.dart';

class StatementDetailScreen extends StatelessWidget {
  final String statementId;
  const StatementDetailScreen({super.key, required this.statementId});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<StatementController>();
    controller.fetchStatementById(statementId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statement Details', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final s = controller.selectedStatement.value;
        if (s == null) {
          return const Center(child: Text('Statement not found'));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF00B2FF), const Color(0xFF00B2FF).withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.currencySymbol}${s.amount.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.type} · ${s.mediaStation}',
                      style: const TextStyle(fontSize: 14, color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        s.status,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Details
              _buildDetail('Statement ID', s.statementId),
              _buildDetail('Ticket', s.ticket),
              _buildDetail('MSISDN', s.maskedMsisdn),
              _buildDetail('Station', s.mediaStation),
              _buildDetail('Station Ref', s.stationRef),
              if (s.showName != null) _buildDetail('Show', s.showName!),
              _buildDetail('Type', s.type),
              _buildDetail('Credits Used', '${s.creditsUsed}'),
              _buildDetail('Currency', s.currency),
              _buildDetail('Date', '${s.createdAt.day}/${s.createdAt.month}/${s.createdAt.year} ${s.createdAt.hour}:${s.createdAt.minute.toString().padLeft(2, '0')}'),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildDetail(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
