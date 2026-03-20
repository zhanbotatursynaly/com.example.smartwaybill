import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../bloc/notifications/notifications_cubit.dart';
import '../../bloc/notifications/notifications_state.dart';
import '../../models/app_notification.dart';

class NotificationsTab extends StatefulWidget {
  const NotificationsTab({super.key});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationsCubit, NotificationsState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }
        if (state.error != null) {
          return Center(child: Text(state.error!, style: const TextStyle(color: AppColors.error)));
        }

        if (state.notifications.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              _InfoCard(
                title: 'System Ready',
                body: 'Notifications will appear when shipments are created or status changes.',
              ),
              SizedBox(height: 10),
              _InfoCard(
                title: 'Tip',
                body: 'Open Reports to create shipments and generate live notifications.',
              ),
            ],
          );
        }

        return RefreshIndicator(
          onRefresh: context.read<NotificationsCubit>().load,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final item = state.notifications[index];
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  context.read<NotificationsCubit>().markAsRead(item.id);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => _NotificationDetailsPage(item: item)),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: item.isRead ? AppColors.surfaceElevated : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: item.isRead ? AppColors.surfaceLight : AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item.isRead ? 'Read' : 'New',
                              style: TextStyle(
                                color: item.isRead ? AppColors.textSecondary : AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: item.isRead ? AppColors.textMuted : AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.title,
                              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.textMuted),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.body,
                        style: const TextStyle(color: AppColors.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(DateFormat('dd MMM yyyy, HH:mm').format(item.createdAt), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                    ],
                  ),
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemCount: state.notifications.length,
          ),
        );
      },
    );
  }
}

class _NotificationDetailsPage extends StatelessWidget {
  final AppNotification item;
  const _NotificationDetailsPage({required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notification Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(item.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(DateFormat('dd MMM yyyy, HH:mm').format(item.createdAt), style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          Text(item.body, style: const TextStyle(fontSize: 16, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String body;
  const _InfoCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
