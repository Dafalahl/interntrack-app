import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import 'state_view.dart';

class ApplicationsPage extends StatelessWidget {
  const ApplicationsPage({super.key});

  Future<void> _syncNow(BuildContext context) async {
    final auth = context.read<AuthController>();
    final apps = context.read<ApplicationsController>();
    final report = await apps.syncPending(
      isStudent: auth.user?.isStudent ?? false,
    );

    if (!context.mounted) return;
    final text = report.offline
        ? 'Masih offline (${report.remaining} antrean tersisa).'
        : 'Sinkron selesai: terkirim=${report.sent}, tercatat=${report.alreadyRecorded}, ditolak=${report.failed}, tersisa=${report.remaining}.';

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final apps = context.watch<ApplicationsController>();
    final isStudent = auth.user?.isStudent ?? false;

    return Column(
      children: [
        if (apps.queue.isNotEmpty)
          Card(
            margin: const EdgeInsets.all(12),
            color: Colors.orange.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Antrean Offline (${apps.queue.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ElevatedButton(
                        onPressed: apps.syncing ? null : () => _syncNow(context),
                        child: apps.syncing
                            ? const SizedBox(
                                height: 14,
                                width: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Sinkronkan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final item in apps.queue)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.title),
                      subtitle: Text(
                        item.lastError ?? 'Menunggu koneksi (ref: ${item.clientRef.substring(0, 8)})',
                        style: TextStyle(
                          color: item.lastError != null ? Colors.red : Colors.grey.shade700,
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Buang dari antrean',
                        onPressed: () => apps.discardPending(item.clientRef),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: isStudent
              ? StateView<List<JobApplication>>(
                  state: apps.state,
                  onRefresh: () => apps.load(isStudent: true),
                  isEmpty: (list) => list.isEmpty,
                  emptyText: 'Belum ada riwayat lamaran.',
                  builder: (context, items) => ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final app = items[index];
                      return Card(
                        child: ListTile(
                          title: Text(app.job?.title ?? 'Lowongan #${app.jobId}'),
                          subtitle: Text(
                            'Status: ${app.status}'
                            '${app.note != null ? '\nCatatan: ${app.note}' : ''}',
                          ),
                        ),
                      );
                    },
                  ),
                )
              : const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Masuk sebagai Penyedia. Gunakan tab Lowongan untuk membuat lowongan baru atau pantau antrean offline di atas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
