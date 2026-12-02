import 'package:flutter/material.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../profile/data/models/employee_details_model.dart';
import '../../../profile/data/services/employee_service.dart';
import '../../data/services/leave_service.dart';
import '../widgets/apply_leave_dialog.dart';

class _LeaveOption {
  final int leaveId;
  final String leaveName;
  final bool isLossOfPay;
  final double? balance;

  const _LeaveOption({
    required this.leaveId,
    required this.leaveName,
    required this.isLossOfPay,
    this.balance,
  });
}

class ApplyLeavePage extends StatefulWidget {
  const ApplyLeavePage({super.key});

  @override
  State<ApplyLeavePage> createState() => _ApplyLeavePageState();
}

class _ApplyLeavePageState extends State<ApplyLeavePage> {
  final _employeeService = EmployeeService();
  final _leaveService = LeaveService();
  List<_LeaveOption>? _leaveOptions;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBalances();
  }

  LeaveBalanceItem? _findMatchingBalance(
    LeaveMasterItem category,
    List<LeaveBalanceItem> balances,
  ) {
    for (final b in balances) {
      if (b.leaveId > 0 && b.leaveId == category.value) {
        return b;
      }
    }
    final catExact = category.name.trim().toLowerCase();
    final catNorm = catExact.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
    for (final b in balances) {
      final balExact = b.leaveName.trim().toLowerCase();
      final balNorm = balExact.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
      if (balExact == catExact || (balNorm.isNotEmpty && balNorm == catNorm)) {
        return b;
      }
    }
    return null;
  }

  Future<void> _loadBalances() async {
    final results = await Future.wait([
      _leaveService.fetchLeaveCategories(),
      _employeeService.fetchEmployeeDashboard(),
    ]);
    final categories = results[0] as List<LeaveMasterItem>;
    final details = results[1] as EmployeeDetailsModel?;
    final balances = details?.leaveBalances ?? [];

    final options = <_LeaveOption>[];
    if (categories.isNotEmpty) {
      for (final cat in categories) {
        final match = _findMatchingBalance(cat, balances);
        final isLop = LeaveBalanceItem(
          leaveId: cat.value,
          leaveName: cat.name,
          closing: 0.0,
        ).isLossOfPay;
        options.add(
          _LeaveOption(
            leaveId: cat.value,
            leaveName: cat.name,
            isLossOfPay: isLop,
            balance: (isLop || match == null)
                ? null
                : (match.closing < 0 ? 0.0 : match.closing),
          ),
        );
      }
    } else {
      for (final b in balances) {
        options.add(
          _LeaveOption(
            leaveId: b.leaveId,
            leaveName: b.leaveName,
            isLossOfPay: b.isLossOfPay,
            balance: b.isLossOfPay ? null : (b.closing < 0 ? 0.0 : b.closing),
          ),
        );
      }
    }

    if (mounted) {
      setState(() {
        _leaveOptions = options;
        _isLoading = false;
      });
    }
  }

  String _formatLeaveTitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed == trimmed.toUpperCase()) {
      return trimmed
          .split(RegExp(r'\s+'))
          .map((word) {
            if (word.isEmpty || word.startsWith('(')) return word;
            return word[0].toUpperCase() + word.substring(1).toLowerCase();
          })
          .join(' ');
    }
    return trimmed;
  }


  void _openApplyLeaveModal({
    required String leaveId,
    required String leaveName,
    double? balance,
  }) {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ApplyLeaveDialog(
        initialLeaveId: leaveId,
        initialLeaveName: leaveName,
        initialBalance: balance,
      ),
    ).then((result) {
      if (result == true) {
        _loadBalances();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text(
          'Apply Leave',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadBalances,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Leave',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose a leave type to apply',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 20),

              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_leaveOptions == null || _leaveOptions!.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_busy_rounded,
                          size: 52,
                          color: AppColors.textMuted.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No Leave Categories Available',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'No active leave categories were found for your profile.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ..._leaveOptions!.map((option) {
                  final nameLower = option.leaveName.toLowerCase();
                  final isSick = nameLower.contains('sick');
                  final isCasual = nameLower.contains('casual');
                  final icon = isSick
                      ? Icons.local_hospital_outlined
                      : (isCasual
                          ? Icons.flight_takeoff_rounded
                          : Icons.calendar_month_outlined);
                  final color = isSick
                      ? const Color(0xFF0D9488)
                      : (isCasual
                          ? const Color(0xFF1E88E5)
                          : const Color(0xFF7C3AED));

                  String? balanceText;
                  if (option.isLossOfPay) {
                    balanceText = 'Unpaid';
                  } else if (option.balance != null) {
                    final val = option.balance!;
                    balanceText = (val % 1 == 0)
                        ? '${val.toInt()} ${val == 1 ? "Day" : "Days"}'
                        : '$val Days';
                  }

                  final formattedTitle = _formatLeaveTitle(option.leaveName);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _LeaveCategoryCard(
                      title: formattedTitle,
                      balanceText: balanceText,
                      icon: icon,
                      color: color,
                      onTap: () => _openApplyLeaveModal(
                        leaveId: option.leaveId.toString(),
                        leaveName: formattedTitle,
                        balance: option.balance,
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeaveCategoryCard extends StatelessWidget {
  final String title;
  final String? balanceText;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _LeaveCategoryCard({
    required this.title,
    this.balanceText,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (balanceText != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: color.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Balance: ',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                balanceText!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
