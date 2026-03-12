import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/supabase_provider.dart';

class ManageCashiersScreen extends ConsumerWidget {
  const ManageCashiersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businessAsync = ref.watch(currentBusinessProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Cashiers')),
      body: businessAsync.when(
        data: (biz) {
          if (biz == null) {
            return const Center(child: Text('No business found'));
          }
          return _CashiersList(businessId: biz.id);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
      ),
      floatingActionButton: businessAsync.whenOrNull(
        data: (biz) => biz != null
            ? FloatingActionButton.extended(
                onPressed: () => _showAddCashierDialog(context, ref, biz.id),
                icon: const Icon(Icons.person_add),
                label: const Text('Add Cashier'),
              )
            : null,
      ),
    );
  }

  void _showAddCashierDialog(
      BuildContext context, WidgetRef ref, String businessId) {
    final emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Cashier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter the email of a registered cashier account to add them to your business.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Cashier Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final email = emailCtrl.text.trim();
              if (email.isEmpty) return;

              // Look up profile by email
              final client = ref.read(supabaseClientProvider);
              final result = await client
                  .from('profiles')
                  .select()
                  .eq('email', email)
                  .eq('role', 'cashier')
                  .maybeSingle();

              if (!ctx.mounted) return;
              if (result == null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('No cashier account found with that email'),
                    backgroundColor: AppTheme.warningColor,
                  ),
                );
                return;
              }

              await ref.read(authRepositoryProvider).addCashierToBusiness(
                    cashierId: result['id'] as String,
                    businessId: businessId,
                  );

              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Cashier added successfully'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _CashiersList extends ConsumerStatefulWidget {
  final String businessId;

  const _CashiersList({required this.businessId});

  @override
  ConsumerState<_CashiersList> createState() => _CashiersListState();
}

class _CashiersListState extends ConsumerState<_CashiersList> {
  List<UserProfile> _cashiers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final cashiers = await ref
        .read(authRepositoryProvider)
        .getCashiersForBusiness(widget.businessId);
    if (mounted) setState(() { _cashiers = cashiers; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_cashiers.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No cashiers yet',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Add cashiers to grant them access to your store',
                style: TextStyle(color: Colors.grey.shade600),
                textAlign: TextAlign.center),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _cashiers.length,
        itemBuilder: (_, i) {
          final cashier = _cashiers[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.secondaryColor.withOpacity(0.15),
                child: Text(
                  cashier.fullName.isNotEmpty
                      ? cashier.fullName[0].toUpperCase()
                      : 'C',
                  style: const TextStyle(
                      color: AppTheme.secondaryColor,
                      fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(cashier.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(cashier.email),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.successColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'CASHIER',
                      style: TextStyle(
                          color: AppTheme.successColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: 'Manage permissions',
                    onPressed: () => context.push(
                      AppConstants.routeCashierPermissions,
                      extra: cashier,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
