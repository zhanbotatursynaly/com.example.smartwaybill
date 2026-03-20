
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/waybill_models.dart';
import '../bloc/waybill_bloc.dart';
import 'waybill_detail_page.dart';
import '../../../scan/presentation/scan_page.dart';

class WaybillListPage extends StatefulWidget {
  const WaybillListPage({super.key});
  @override State<WaybillListPage> createState() => _WaybillListPageState();
}

class _WaybillListPageState extends State<WaybillListPage> {
  String _filter = 'all';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Waybills'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () => context.read<WaybillBloc>().add(WaybillsLoaded()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanPage())),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('Scan New', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          _SearchBar(onChanged: (v) => setState(() => _search = v)),
          _FilterChips(current: _filter, onSelect: (v) => setState(() => _filter = v)),
          Expanded(
            child: BlocConsumer<WaybillBloc, WaybillState>(
              listener: (context, state) {
                if (state is WaybillActionSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
                }
                if (state is WaybillFailure) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
                }
              },
              builder: (context, state) {
                if (state is WaybillLoading) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                }
                List<WaybillModel> ws = state is WaybillsLoadSuccess ? state.waybills : [];
                // Filter
                if (_filter != 'all') ws = ws.where((w) => w.status == _filter).toList();
                // Search
                if (_search.isNotEmpty) {
                  final q = _search.toLowerCase();
                  ws = ws.where((w) => w.title.toLowerCase().contains(q) || (w.paperData?.cargoName ?? '').toLowerCase().contains(q)).toList();
                }
                if (ws.isEmpty) return _EmptyList(filter: _filter);
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: ws.length,
                  itemBuilder: (ctx, i) => _WaybillCard(
                    waybill: ws[i],
                    onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => WaybillDetailPage(waybill: ws[i]))),
                    onDelete: () => _confirmDelete(ctx, ws[i].id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: const Text('Delete Waybill', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('This cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              context.read<WaybillBloc>().add(WaybillDeleted(id));
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: const InputDecoration(
          hintText: 'Search waybills...',
          prefixIcon: Icon(Icons.search, color: AppColors.textMuted, size: 20),
          contentPadding: EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final String current;
  final ValueChanged<String> onSelect;
  const _FilterChips({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final options = [
      ('all', 'All'),
      (WaybillStatus.ready, 'Ready'),
      (WaybillStatus.mismatch, 'Errors'),
      (WaybillStatus.draft, 'Draft'),
    ];
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: options.map((o) {
          final isActive = current == o.$1;
          return GestureDetector(
            onTap: () => onSelect(o.$1),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? AppColors.primary : AppColors.border),
              ),
              child: Text(o.$2, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isActive ? Colors.black : AppColors.textSecondary)),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _WaybillCard extends StatelessWidget {
  final WaybillModel waybill;
  final VoidCallback onTap, onDelete;
  const _WaybillCard({required this.waybill, required this.onTap, required this.onDelete});

  Color get _color {
    switch (waybill.status) {
      case WaybillStatus.ready: return AppColors.success;
      case WaybillStatus.mismatch: return AppColors.error;
      case WaybillStatus.fixed: return AppColors.warning;
      default: return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: waybill.hasErrors ? AppColors.error.withValues(alpha: 0.4) : AppColors.border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: _color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      waybill.status == WaybillStatus.ready ? Icons.check_circle : Icons.description_outlined,
                      color: _color, size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(waybill.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text(
                          waybill.paperData != null ? '${waybill.paperData!.cargoName} · ${waybill.paperData!.weight} ${waybill.paperData!.weightUnit}' : 'No data extracted',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: _color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                        child: Text(waybill.status.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _color)),
                      ),
                      const SizedBox(height: 4),
                      Text(_formatDate(waybill.createdAt), style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),
            if (waybill.mismatches.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  border: const Border(top: BorderSide(color: AppColors.border)),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_rounded, color: AppColors.error, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      '${waybill.mismatchCount} mismatch${waybill.mismatchCount > 1 ? "es" : ""} detected — tap to fix',
                      style: const TextStyle(fontSize: 12, color: AppColors.error, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: onDelete,
                      child: const Icon(Icons.delete_outline, color: AppColors.textMuted, size: 18),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _EmptyList extends StatelessWidget {
  final String filter;
  const _EmptyList({required this.filter});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.inbox_outlined, size: 64, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(
            filter == 'all' ? 'No waybills yet' : 'No $filter waybills',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Text('Scan a document to get started', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
