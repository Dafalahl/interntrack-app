import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/auth_controller.dart';
import '../state/jobs_controller.dart';
import 'state_view.dart';

class JobsPage extends StatelessWidget {
  const JobsPage({super.key});

  Future<void> _showApplyDialog(BuildContext context, JobPosting job) async {
    final noteCtrl = TextEditingController();
    final apps = context.read<ApplicationsController>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Lamar: ${job.title}'),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Catatan Singkat (opsional, min 5 huruf jika diisi)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kirim Lamaran'),
          ),
        ],
      ),
    );

    final note = noteCtrl.text;
    noteCtrl.dispose();
    if (confirmed != true || !context.mounted) return;

    final (outcome, msg) = await apps.applyJob(job, note: note);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: outcome == null ? Colors.red : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jobs = context.watch<JobsController>();
    final auth = context.watch<AuthController>();
    final apps = context.watch<ApplicationsController>();
    final isStudent = auth.user?.isStudent ?? false;

    return StateView<List<JobPosting>>(
      state: jobs.state,
      onRefresh: jobs.load,
      isEmpty: (list) => list.isEmpty,
      emptyText: 'Belum ada lowongan magang yang dibuka.',
      builder: (context, items) => ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final job = items[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${job.providerName ?? 'Mitra'} • Kuota: ${job.quota} • ${job.status}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(job.description),
                  if (isStudent) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: apps.submitting
                            ? null
                            : () => _showApplyDialog(context, job),
                        child: const Text('Lamar'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
