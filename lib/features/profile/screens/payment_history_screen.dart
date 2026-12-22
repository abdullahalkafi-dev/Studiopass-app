import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/config/app_features.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import '../widgets/va_rows.dart';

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

    return VaScaffold(
      appBar: vaInnerAppBar(
        context,
        title: AppFeatures.paymentsEnabled ? 'Payment history' : 'Credit history',
      ),
      body: _buildBody(colors),
    );
  }

  Widget _buildBody(AppColorScheme colors) {
    if (_isLoading && _transactions.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_error != null && _transactions.isEmpty) {
      return Center(
        child: VaEmptyState(
          icon: LucideIcons.wifiOff,
          title: 'Could not load history',
          message: _error,
          action: VaTextPill('Retry', onTap: () => _fetchTransactions(refresh: true)),
        ),
      );
    }

    if (_transactions.isEmpty) {
      return Center(
        child: VaEmptyState(
          icon: LucideIcons.wallet,
          title: AppFeatures.paymentsEnabled ? 'No payment history yet' : 'No credit history yet',
          message: 'Credits you buy or receive will show here.',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchTransactions(refresh: true),
      color: AppColors.primary,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(19.w, 8.h, 19.w, 24.h),
        itemCount: _transactions.length + (_hasMore ? 1 : 0),
        separatorBuilder: (_, _) => SizedBox(height: 8.h),
        itemBuilder: (context, index) {
          if (index == _transactions.length) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(16.r),
                child: CircularProgressIndicator(strokeWidth: 2.r, color: AppColors.primary),
              ),
            );
          }

          final tx = _transactions[index];
          return _buildTransactionCard(context, tx, colors);
        },
      ),
    );
  }

  /// VA1: client activity row: 36 wash icon circle, title 17 w500, station and time muted,
  /// signed amount on the right (accent when credits came in)
  Widget _buildTransactionCard(BuildContext context, Map<String, dynamic> tx, AppColorScheme colors) {
    final type = tx['type'] as String? ?? 'transaction';
    final amount = (tx['amount'] ?? 0) as num;
    final isFree = tx['isFree'] == true;
    final createdAt = tx['createdAt'] as String? ?? '';
    final station = tx['station'] as Map<String, dynamic>?;
    final stationName = station?['name'] as String? ?? 'StudioPass';

    String title;
    IconData iconData;
    String? extra;
    final incoming = type == 'admin_grant' || type == 'purchase' || type == 'challenge_reward' || (amount > 0 && !type.contains('deduction'));

    if (type == 'admin_grant') {
      title = 'Free Studio Credits';
      iconData = LucideIcons.gift;
      extra = 'Free';
    } else if (type == 'purchase') {
      title = 'Studio Credit purchase';
      iconData = LucideIcons.wallet;
      final localAmount = tx['localAmount'];
      final currency = tx['currency'] ?? '';
      if (localAmount != null && currency.toString().isNotEmpty) extra = '$localAmount $currency';
    } else if (type == 'message_deduction') {
      title = 'Message sent';
      iconData = LucideIcons.messageCircle;
    } else if (type == 'call_deduction') {
      title = 'Voice call';
      iconData = LucideIcons.phone;
    } else if (type == 'challenge_reward') {
      title = 'Challenge reward';
      iconData = LucideIcons.trophy;
    } else {
      title = type.replaceAll('_', ' ').capitalizeFirst ?? type;
      iconData = LucideIcons.receipt;
    }
    if (isFree && extra == null) extra = 'Free';

    final shown = incoming ? '+${amount.abs()}' : '\u2212${amount.abs()}';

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

    return VaRowCard(
      leading: VaRowIcon(iconData),
      title: title,
      subtitle: [stationName, timeStr, ?extra].where((e) => e.isNotEmpty).join(' \u00b7 '),
      trailing: Text(
        shown,
        style: TextStyle(
          color: incoming ? colors.accentText : colors.textPrimary,
          fontSize: 16.sp,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
