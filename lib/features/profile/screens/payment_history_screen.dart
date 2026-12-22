import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/theme/app_colors.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  List<Map<String, dynamic>> _transactions = [];
  bool _isLoading = true;
  bool _isFetching = false;
  String? _error;
  int _page = 1;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchTransactions();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (_hasMore && !_isFetching) {
        _fetchTransactions();
      }
    }
  }

  Future<void> _fetchTransactions({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
      _hasMore = true;
    }
    if (!_hasMore || _isFetching) return;
    _isFetching = true;

    try {
      setState(() {
        if (_page == 1) _isLoading = true;
        _error = null;
      });

      final response = await ApiService.get(
        '${ApiEndpoints.creditTransactions}?page=$_page&limit=20',
      );
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = result['data'] as List? ?? [];
        final meta = result['meta'];
        setState(() {
          if (_page == 1) _transactions = [];
          _transactions.addAll(data.cast<Map<String, dynamic>>());
          _hasMore = meta != null && _page < (meta['totalPage'] ?? 1);
          _page++;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to load transaction history';
        _isLoading = false;
      });
    } finally {
      _isFetching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: colors.background,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Payment History',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: _buildBody(colors),
    );
  }

  Widget _buildBody(dynamic colors) {
    if (_isLoading && _transactions.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_error != null && _transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48.r, color: colors.textSecondary),
            SizedBox(height: 12.h),
            Text(
              _error!,
              style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
            ),
            SizedBox(height: 16.h),
            TextButton(
              onPressed: () => _fetchTransactions(refresh: true),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 48.r, color: colors.textSecondary),
            SizedBox(height: 12.h),
            Text(
              'No payment history yet',
              style: TextStyle(color: colors.textSecondary, fontSize: 16.sp),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchTransactions(refresh: true),
      color: AppColors.primary,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        itemCount: _transactions.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _transactions.length) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(16.r),
                child: CircularProgressIndicator(strokeWidth: 2.r),
              ),
            );
          }

          final tx = _transactions[index];
          return _buildTransactionCard(context, tx, colors);
        },
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, Map<String, dynamic> tx, dynamic colors) {
    final type = tx['type'] as String? ?? 'transaction';
    final amount = (tx['amount'] ?? 0) as num;
    final isFree = tx['isFree'] == true;
    final createdAt = tx['createdAt'] as String? ?? '';
    final station = tx['station'] as Map<String, dynamic>?;
    final stationName = station?['name'] as String? ?? 'System';

    // Title & Icon & Color selection based on transaction type
    String title = 'Transaction';
    IconData iconData = Icons.receipt_long;
    Color iconColor = AppColors.primary;
    Color iconBgColor = AppColors.primary.withValues(alpha: 0.15);
    String amountText = '';

    if (type == 'admin_grant') {
      title = 'Free Studio Credits Granted';
      iconData = Icons.card_giftcard;
      iconColor = const Color(0xFF00B2FF);
      iconBgColor = const Color(0xFF00B2FF).withValues(alpha: 0.15);
      amountText = '+$amount Studio Credits (Free)';
    } else if (type == 'purchase') {
      title = 'Studio Credit Purchase';
      iconData = Icons.account_balance_wallet;
      iconColor = Colors.green;
      iconBgColor = Colors.green.withValues(alpha: 0.15);
      final localAmount = tx['localAmount'];
      final currency = tx['currency'] ?? '';
      if (localAmount != null && currency.toString().isNotEmpty) {
        amountText = '+$amount Studio Credits ($localAmount $currency)';
      } else {
        amountText = '+$amount Studio Credits';
      }
    } else if (type == 'message_deduction') {
      title = 'Message Sent';
      iconData = Icons.message_outlined;
      iconColor = Colors.blueAccent;
      iconBgColor = Colors.blueAccent.withValues(alpha: 0.15);
      amountText = '-${amount.abs()} Studio Credit';
    } else if (type == 'call_deduction') {
      title = 'Voice Call';
      iconData = Icons.phone_outlined;
      iconColor = Colors.orange;
      iconBgColor = Colors.orange.withValues(alpha: 0.15);
      amountText = '-${amount.abs()} Studio Credit';
    } else if (type == 'challenge_reward') {
      title = 'Challenge Reward';
      iconData = Icons.emoji_events_outlined;
      iconColor = Colors.amber;
      iconBgColor = Colors.amber.withValues(alpha: 0.15);
      amountText = '+$amount Studio Credits';
    } else {
      title = type.replaceAll('_', ' ').capitalizeFirst ?? type;
      amountText = '${amount >= 0 ? '+' : ''}$amount Studio Credits';
    }

    // Format local time
    String timeStr = '';
    if (createdAt.isNotEmpty) {
      try {
        final dt = DateTime.parse(createdAt).toLocal();
        final h = dt.hour;
        final m = dt.minute.toString().padLeft(2, '0');
        final period = h >= 12 ? 'PM' : 'AM';
        final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
        timeStr = '${dt.day}/${dt.month}/${dt.year} $h12:$m $period';
      } catch (_) {
        timeStr = createdAt;
      }
    }

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colors.border, width: 0.5),
      ),
      child: Row(
        children: [
          // Status / Type Icon
          Container(
            width: 44.r,
            height: 44.r,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              iconData,
              color: iconColor,
              size: 20.r,
            ),
          ),
          SizedBox(width: 12.w),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '$stationName  $timeStr',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          // Amount
          Text(
            amountText,
            style: TextStyle(
              color: amount > 0 || isFree ? Colors.green : colors.textPrimary,
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
