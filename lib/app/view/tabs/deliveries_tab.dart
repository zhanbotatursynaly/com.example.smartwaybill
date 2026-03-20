import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../bloc/deliveries/deliveries_cubit.dart';
import '../../bloc/deliveries/deliveries_state.dart';
import '../../models/shipment.dart';

class DeliveriesTab extends StatefulWidget {
  const DeliveriesTab({super.key});

  @override
  State<DeliveriesTab> createState() => _DeliveriesTabState();
}

class _DeliveriesTabState extends State<DeliveriesTab> {
  bool _showIncoming = false;

  @override
  void initState() {
    super.initState();
    context.read<DeliveriesCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DeliveriesCubit, DeliveriesState>(
      builder: (context, state) {
        final incomingCount = state.shipments.where((shipment) => shipment.status == ShipmentStatus.pickedUp).length;
        final inTransitCount = state.shipments.where((shipment) => shipment.status == ShipmentStatus.inTransit).length;
        final list = state.shipments.where((shipment) {
          if (_showIncoming) return shipment.status == ShipmentStatus.pickedUp;
          return shipment.status == ShipmentStatus.inTransit;
        }).toList();

        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        return Column(
          children: [
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _showIncoming = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: _showIncoming ? Colors.transparent : AppColors.primary, width: 2.4)),
                          ),
                          child: Text('In-Transit ($inTransitCount)', textAlign: TextAlign.center, style: TextStyle(color: _showIncoming ? AppColors.textSecondary : AppColors.primary, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _showIncoming = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: _showIncoming ? AppColors.primary : Colors.transparent, width: 2.4)),
                          ),
                          child: Text('Incoming ($incomingCount)', textAlign: TextAlign.center, style: TextStyle(color: _showIncoming ? AppColors.primary : AppColors.textSecondary, fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: context.read<DeliveriesCubit>().load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (state.error != null)
                      Text(state.error!, style: const TextStyle(color: AppColors.error))
                    else if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: Text('No delivery items', style: TextStyle(color: AppColors.textSecondary))),
                      )
                    else
                      ...list.map((shipment) => _DeliveryCard(shipment: shipment, isBusy: state.isLoading)),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  final Shipment shipment;
  final bool isBusy;
  const _DeliveryCard({required this.shipment, required this.isBusy});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => _DeliveryDetailsPage(shipment: shipment)),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Text('₸${shipment.deliveryFee.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w900, fontSize: 18)),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    shipment.receiverAddress.split(',').first,
                    style: const TextStyle(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.chevron_right, size: 24),
                Expanded(
                  child: Text(
                    shipment.receiverAddress,
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: Text('Receiver\n${shipment.receiverName}', style: const TextStyle(color: AppColors.textSecondary))),
                Expanded(child: Text('Phone\n${shipment.receiverPhone}', textAlign: TextAlign.end, style: const TextStyle(color: AppColors.textSecondary))),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Status Timeline', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  ...shipment.timeline.take(2).map(
                    (entry) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 88, child: Text(DateFormat('MM/dd HH:mm').format(entry.timestamp), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
                        Container(width: 26, alignment: Alignment.center, child: const Icon(Icons.radio_button_checked, color: AppColors.primary, size: 14)),
                        Expanded(
                          child: Text(
                            entry.details,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: AppColors.textPrimary),
                    onPressed: isBusy
                        ? null
                        : () async {
                            final ok = await context.read<DeliveriesCubit>().markUnsuccessful(shipment);
                            if (!context.mounted) return;
                            if (ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Shipment marked as unsuccessful. It has been moved out of current filter.')),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Could not update shipment status. Please try again.')),
                              );
                            }
                          },
                    child: const Text('UNSUCCESSFUL'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isBusy
                        ? null
                        : () async {
                            final ok = await context.read<DeliveriesCubit>().markDelivered(shipment);
                            if (!context.mounted) return;
                            if (ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Shipment marked as delivered. It has been moved out of current filter.')),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Could not update shipment status. Please try again.')),
                              );
                            }
                          },
                    child: const Text('DELIVERED'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DeliveryDetailsPage extends StatelessWidget {
  final Shipment shipment;
  const _DeliveryDetailsPage({required this.shipment});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(shipment.shipmentNumber, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('Receiver: ${shipment.receiverName}', style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Text('Phone: ${shipment.receiverPhone}'),
          const SizedBox(height: 8),
          Text('Address: ${shipment.receiverAddress}'),
          const SizedBox(height: 8),
          Text('Delivery Fee: ₸${shipment.deliveryFee.toStringAsFixed(2)}'),
          const SizedBox(height: 16),
          const Text('Timeline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...shipment.timeline.map(
            (entry) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.fiber_manual_record, color: AppColors.primary, size: 12),
              title: Text(entry.title),
              subtitle: Text('${entry.details}\n${DateFormat('dd MMM yyyy, HH:mm').format(entry.timestamp)}'),
            ),
          ),
        ],
      ),
    );
  }
}
