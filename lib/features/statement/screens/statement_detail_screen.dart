import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/statement/controllers/statement_controller.dart';

class StatementDetailScreen extends StatelessWidget {
  final String statementId;
  const StatementDetailScreen({super.key, required this.statementId});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<StatementController>();
    controller.fetchStatementById(statementId);
    final colors = AppColorScheme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statement Details', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        elevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final s = controller.selectedStatement.value;
        if (s == null) {
          return Center(child: Text('Statement not found', style: TextStyle(color: colors.textSecondary)));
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
                    colors: [const Color(0xFF00B4F5), const Color(0xFF00B4F5).withOpacity(0.7)],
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
              _buildDetail(context, 'Ticket', s.ticket),
              _buildDetail(context, 'MSISDN', s.maskedMsisdn),
              _buildDetail(context, 'Station', s.mediaStation),
              _buildDetail(context, 'Station Ref', s.stationRef),
              if (s.showName != null) _buildDetail(context, 'Show', s.showName!),
              _buildDetail(context, 'Type', s.type),
              _buildDetail(context, 'Credits Used', '${s.creditsUsed}'),
              _buildDetail(context, 'Currency', s.currency),
              _buildDetail(context, 'Date', _formatDateTime(s.createdAt)),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildDetail(BuildContext context, String label, String value) {
    final colors = AppColorScheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: colors.textSecondary)),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: colors.textPrimary)),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final ampm = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${local.day}/${local.month}/${local.year} $h12:$minute $ampm';
  }
}
