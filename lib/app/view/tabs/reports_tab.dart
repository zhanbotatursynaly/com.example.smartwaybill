import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../bloc/reports/reports_cubit.dart';
import '../../bloc/reports/reports_state.dart';
import '../../models/shipment.dart';
import '../widgets/status_chip.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  String _search = '';
  ShipmentStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    context.read<ReportsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReportsCubit, ReportsState>(
      builder: (context, state) {
        final filtered = state.shipments.where((shipment) {
          final matchesSearch = _search.isEmpty ||
              shipment.shipmentNumber.toLowerCase().contains(_search.toLowerCase()) ||
              shipment.receiverName.toLowerCase().contains(_search.toLowerCase());
          final matchesStatus = _selectedStatus == null || shipment.status == _selectedStatus;
          return matchesSearch && matchesStatus;
        }).toList();

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                children: [
                  const Text('Reports', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search shipment number',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => _search = value.trim()),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const SizedBox(
                        width: 220,
                        child: Text('Kazakhstan Shipment Reports', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        onPressed: () => _showCreateShipmentDialog(context),
                        icon: const Icon(Icons.add_box_outlined),
                        tooltip: 'Create shipment',
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                            initialDateRange: DateTimeRange(start: state.filter.from, end: state.filter.to),
                          );
                          if (picked != null && context.mounted) {
                            context.read<ReportsCubit>().changeFilter(DateTimeRangeFilter(from: picked.start, to: picked.end));
                          }
                        },
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: const Text('Select Dates'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(label: 'ALL', selected: _selectedStatus == null, onTap: () => setState(() => _selectedStatus = null)),
                      _FilterChip(label: 'DELIVERED', selected: _selectedStatus == ShipmentStatus.delivered, onTap: () => setState(() => _selectedStatus = ShipmentStatus.delivered)),
                      _FilterChip(label: 'UNSUCCESSFUL', selected: _selectedStatus == ShipmentStatus.unsuccessful, onTap: () => setState(() => _selectedStatus = ShipmentStatus.unsuccessful)),
                      _FilterChip(label: 'IN-TRANSIT', selected: _selectedStatus == ShipmentStatus.inTransit, onTap: () => setState(() => _selectedStatus = ShipmentStatus.inTransit)),
                      _FilterChip(label: 'CANCELLED', selected: _selectedStatus == ShipmentStatus.cancelled, onTap: () => setState(() => _selectedStatus = ShipmentStatus.cancelled)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Reports from ${DateFormat('MMMM d, y').format(state.filter.from)} - ${DateFormat('MMMM d, y').format(state.filter.to)}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  if (state.error != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(state.error!, style: const TextStyle(color: AppColors.error)),
                    )
                  else if (state.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    )
                  else if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No reports yet. Create your first KZ shipment to start tracking history.',
                          style: TextStyle(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...filtered.map((shipment) => _ReportCard(
                          shipment: shipment,
                          onDelete: () => context.read<ReportsCubit>().deleteShipment(shipment.id),
                        )),
                ],
              ),
            ),
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Export report stub: connect PDF/CSV generator.')),
                    );
                  },
                  child: const Text('EXPORT REPORT'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showCreateShipmentDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final shipmentController = TextEditingController();
    final receiverNameController = TextEditingController();
    final receiverPhoneController = TextEditingController();
    final receiverAddressController = TextEditingController();
    final feeController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Create Shipment'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: shipmentController,
                    decoration: const InputDecoration(labelText: 'Shipment Number'),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: receiverNameController,
                    decoration: const InputDecoration(labelText: 'Receiver Name'),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: receiverPhoneController,
                    decoration: const InputDecoration(labelText: 'Receiver Phone'),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: receiverAddressController,
                    decoration: const InputDecoration(labelText: 'Receiver Address (e.g. Almaty, Kazakhstan)'),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: feeController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Delivery Fee'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Required';
                      return double.tryParse(value.trim()) == null ? 'Invalid number' : null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                context.read<ReportsCubit>().createShipment(
                      shipmentNumber: shipmentController.text.trim(),
                      receiverName: receiverNameController.text.trim(),
                      receiverPhone: receiverPhoneController.text.trim(),
                      receiverAddress: receiverAddressController.text.trim(),
                      deliveryFee: double.parse(feeController.text.trim()),
                    );
                Navigator.pop(dialogContext);
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.accent : AppColors.border),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final Shipment shipment;
  final VoidCallback onDelete;
  const _ReportCard({required this.shipment, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.inventory_2_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Shipment Number', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    Text(
                      shipment.shipmentNumber,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              StatusChip(status: shipment.status),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  shipment.receiverAddress.split(',').first,
                  style: const TextStyle(fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.chevron_right, size: 28),
              Expanded(
                child: Text(
                  shipment.receiverAddress,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('Receiver: ${shipment.receiverName}', style: const TextStyle(color: AppColors.textSecondary))),
              Text('₸${shipment.deliveryFee.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.success)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _openDetails(context, shipment),
              child: const Text('VIEW DETAILS'),
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(BuildContext context, Shipment shipment) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                Text(shipment.shipmentNumber, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(shipment.receiverName, style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                StatusChip(status: shipment.status),
                const SizedBox(height: 14),
                Text('Receiver Number: ${shipment.receiverPhone}'),
                const SizedBox(height: 6),
                Text('Address: ${shipment.receiverAddress}'),
                const SizedBox(height: 6),
                Text('Delivery fee: ₸${shipment.deliveryFee.toStringAsFixed(2)}'),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onDelete();
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('DELETE SHIPMENT'),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Timeline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                ...shipment.timeline.map(
                  (entry) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(radius: 12, backgroundColor: AppColors.primary),
                    title: Text(entry.title),
                    subtitle: Text('${entry.details}\n${DateFormat('MMM d, HH:mm').format(entry.timestamp)}'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
