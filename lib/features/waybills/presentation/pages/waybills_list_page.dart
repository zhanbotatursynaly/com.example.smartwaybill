import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/waybill_models.dart';
import '../bloc/waybill_bloc.dart';
import '../widgets/waybill_card.dart';
import 'waybill_detail_page.dart';
import 'create_waybill_page.dart';

class WaybillsListPage extends StatefulWidget {
  const WaybillsListPage({super.key});
  @override State<WaybillsListPage> createState() => _WaybillsListPageState();
}

class _WaybillsListPageState extends State<WaybillsListPage> {
  String _filter = 'all';
  String _search = '';

  @override
  void initState() {
    super.initState();
    context.read<WaybillBloc>().add(WaybillsLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Waybills', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () => context.read<WaybillBloc>().add(WaybillsLoadRequested()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateWaybillPage())),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('New Waybill', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Search waybills...',
                prefixIcon: Icon(Icons.search, color: AppColors.textMuted, size: 20),
              ),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),

          // Filter tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                _filterChip('all', 'All'),
                _filterChip('mismatch', 'Issues'),
                _filterChip('ready', 'Ready'),
                _filterChip('draft', 'Draft'),
              ],
            ),
          ),

          // List
          Expanded(
            child: BlocConsumer<WaybillBloc, WaybillState>(
              listener: (context, state) {
                if (state is WaybillError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message, style: const TextStyle(color: AppColors.error))),
                  );
                }
              },
              builder: (context, state) {
                if (state is WaybillLoading) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                }
                if (state is WaybillsLoadSuccess) {
                  final filtered = state.waybills.where((w) {
                    final matchesFilter = _filter == 'all' || w.status == _filter;
                    final matchesSearch = _search.isEmpty ||
                        w.title.toLowerCase().contains(_search);
                    return matchesFilter && matchesSearch;
                  }).toList();

                  if (filtered.isEmpty) {
                    return _emptyState();
                  }

                  final waybillBloc = context.read<WaybillBloc>();

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final w = filtered[i];
                      return WaybillCard(
                        waybill: w,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => WaybillDetailPage(waybill: w)),
                        ).then((_) {
                          if (mounted) waybillBloc.add(WaybillsLoadRequested());
                        }),
                        onDelete: () => _confirmDelete(context, w),
                      );
                    },
                  );
                }
                return _emptyState();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w600,
            color: isSelected ? Colors.black : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.description_outlined, size: 36, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          const Text('No waybills found', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text('Tap + to scan and create a new waybill', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WaybillModel w) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: const Text('Delete Waybill', style: TextStyle(color: AppColors.textPrimary)),
        content: Text('Delete "${w.title}"? This cannot be undone.', style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<WaybillBloc>().add(WaybillDeleted(w.id));
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
