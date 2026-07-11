import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/features/statement/controllers/statement_controller.dart';
import 'package:studiopass/features/statement/screens/statement_detail_screen.dart';

class StatementListScreen extends StatelessWidget {
  const StatementListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(StatementController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Listener Statements', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Column(
        children: [
          // KPI Cards
          Obx(() => Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                _buildKpi('Interactions', controller.totalInteractions.value, Icons.show_chart, const Color(0xFF00B2FF)),
                const SizedBox(width: 8),
                _buildKpi('Messages', controller.totalMessages.value, Icons.message, Colors.purple),
                const SizedBox(width: 8),
                _buildKpi('Calls', controller.totalCalls.value, Icons.phone, Colors.green),
              ],
            ),
          )),
          const SizedBox(height: 12),

          // Statement List
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.statements.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.statements.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text('No statements yet', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.refreshStatements(),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: controller.statements.length,
                  itemBuilder: (context, index) {
                    final s = controller.statements[index];
                    return GestureDetector(
                      onTap: () => Get.to(() => StatementDetailScreen(statementId: s.id)),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: s.type == "Message"
                                    ? Colors.purple.withOpacity(0.1)
                                    : Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                s.type == "Message" ? Icons.message : Icons.phone,
                                size: 18,
                                color: s.type == "Message" ? Colors.purple : Colors.green,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.mediaStation,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.showName ?? s.type,
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${s.currencySymbol}${s.amount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF00B2FF),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formatDate(s.createdAt),
                                  style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildKpi(String label, int value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 6),
            Text(
              value.toString(),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color),
            ),
            Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
