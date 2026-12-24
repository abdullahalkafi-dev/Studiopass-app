import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_theme.dart';

enum StatusMenuAction { report, toggleMute }

/// Values the server accepts, with what the listener reads.
const statusReportReasons = <String, String>{
  'spam': 'Spam or scam',
  'offensive': 'Offensive or hateful',
  'sexual_or_violent': 'Sexual or violent',
  'misleading': 'False or misleading',
  'other': 'Something else',
};

RoundedRectangleBorder _sheetShape() =>
    RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)));

/// The three-dot menu of the status viewer.
Future<StatusMenuAction?> showStatusMenu(BuildContext context, {required String stationName, required bool muted}) {
  final colors = AppColorScheme.of(context);
  return showModalBottomSheet<StatusMenuAction>(
    context: context,
    backgroundColor: colors.cardBackground,
    shape: _sheetShape(),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(LucideIcons.flag, color: colors.textPrimary, size: 22.r),
              title: Text('Report status', style: TextStyle(color: colors.textPrimary)),
              onTap: () => Navigator.of(sheetContext).pop(StatusMenuAction.report),
            ),
            ListTile(
              leading: Icon(muted ? LucideIcons.bell : LucideIcons.bellOff, color: colors.textPrimary, size: 22.r),
              title: Text(muted ? 'Unmute updates' : 'Mute updates', style: TextStyle(color: colors.textPrimary)),
              subtitle: Text(
                muted ? 'Show status updates from $stationName again' : 'Hide status updates from $stationName. You can still chat.',
                style: TextStyle(color: colors.textSecondary, fontSize: 13.sp),
              ),
              onTap: () => Navigator.of(sheetContext).pop(StatusMenuAction.toggleMute),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Reason, optional note, send. [onSend] returns null when sent, otherwise what to tell the listener.
/// Completes with true when the report was sent.
Future<bool> showStatusReportSheet(
  BuildContext context, {
  required Future<String?> Function(String reason, String note) onSend,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColorScheme.of(context).cardBackground,
    shape: _sheetShape(),
    builder: (_) => StatusReportForm(onSend: onSend),
  );
  return sent == true;
}

class StatusReportForm extends StatefulWidget {
  final Future<String?> Function(String reason, String note) onSend;

  const StatusReportForm({super.key, required this.onSend});

  @override
  State<StatusReportForm> createState() => _StatusReportFormState();
}

class _StatusReportFormState extends State<StatusReportForm> {
  final _note = TextEditingController();
  String? _reason;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await widget.onSend(reason, _note.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 14.h + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Report status',
              style: TextStyle(
                fontFamily: AppFonts.display,
                fontSize: 19.sp,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              'What is wrong with it? The station will not see who reported it.',
              style: TextStyle(color: colors.textSecondary, fontSize: 13.5.sp),
            ),
            SizedBox(height: 8.h),
            for (final reason in statusReportReasons.entries) _reasonRow(colors, reason.key, reason.value),
            SizedBox(height: 8.h),
            TextField(
              controller: _note,
              enabled: !_sending,
              minLines: 1,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(color: colors.textPrimary, fontSize: 15.sp),
              decoration: InputDecoration(
                hintText: 'Add a note (optional)',
                hintStyle: TextStyle(color: colors.textSecondary, fontSize: 15.sp),
                filled: true,
                fillColor: colors.inputBackground,
                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14.r)),
                // In dark mode the field has the colour of the sheet; the line shows where it is
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide(color: colors.border),
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Text(_error!, style: TextStyle(color: AppColors.error, fontSize: 13.sp)),
              ),
            SizedBox(height: 4.h),
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                onPressed: _reason == null || _sending ? null : _send,
                child: _sending
                    ? SizedBox(width: 20.r, height: 20.r, child: const CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Send report'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reasonRow(AppColorScheme colors, String value, String label) {
    final selected = _reason == value;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(12.r),
        onTap: _sending ? null : () => setState(() => _reason = value),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: 46.h),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 21.r,
                color: selected ? AppColors.primary : colors.textSecondary,
              ),
              SizedBox(width: 12.w),
              Expanded(child: Text(label, style: TextStyle(color: colors.textPrimary, fontSize: 15.sp))),
            ],
          ),
        ),
      ),
    );
  }
}
