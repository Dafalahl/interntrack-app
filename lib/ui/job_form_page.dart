import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/applications_controller.dart';
import '../state/jobs_controller.dart';

class JobFormPage extends StatefulWidget {
  const JobFormPage({super.key, this.job});

  /// Kalau diisi, form berjalan dalam mode edit.
  final JobPosting? job;

  @override
  State<JobFormPage> createState() => _JobFormPageState();
}

class _JobFormPageState extends State<JobFormPage> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _mapsUrlCtrl = TextEditingController();
  final _quotaCtrl = TextEditingController(text: '2');

  bool get _isEdit => widget.job != null;

  @override
  void initState() {
    super.initState();
    final job = widget.job;
    if (job != null) {
      _titleCtrl.text = job.title;
      _descCtrl.text = job.description;
      _locationCtrl.text = job.location ?? '';
      _mapsUrlCtrl.text = job.mapsUrl ?? '';
      _quotaCtrl.text = job.quota.toString();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<JobsController>().clearFormErrors();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _mapsUrlCtrl.dispose();
    _quotaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final jobs = context.read<JobsController>();

    if (_isEdit) {
      final (ok, msg) = await jobs.updateJob(
        widget.job!.id,
        title: _titleCtrl.text,
        description: _descCtrl.text,
        location: _locationCtrl.text,
        mapsUrl: _mapsUrlCtrl.text,
        quotaText: _quotaCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: ok ? null : Colors.red),
      );
      if (ok) Navigator.pop(context);
      return;
    }

    final apps = context.read<ApplicationsController>();

    final (outcome, msg) = await jobs.createJob(
      title: _titleCtrl.text,
      description: _descCtrl.text,
      location: _locationCtrl.text,
      mapsUrl: _mapsUrlCtrl.text,
      quotaText: _quotaCtrl.text,
    );

    if (!mounted) return;

    if (outcome != null) {
      await apps.refreshQueue();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = context.watch<JobsController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Lowongan Magang' : 'Buat Lowongan Magang'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: 'Judul Posisi',
                border: const OutlineInputBorder(),
                errorText: jobs.fieldErrors['title'],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Deskripsi Singkat',
                border: const OutlineInputBorder(),
                errorText: jobs.fieldErrors['description'],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _locationCtrl,
              decoration: InputDecoration(
                labelText: 'Lokasi / Daerah',
                hintText: 'Contoh: Magelang, Yogyakarta, Semarang',
                border: const OutlineInputBorder(),
                errorText: jobs.fieldErrors['location'],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _mapsUrlCtrl,
              decoration: InputDecoration(
                labelText: 'Link Google Maps (Opsional)',
                hintText: 'https://maps.google.com/...',
                border: const OutlineInputBorder(),
                errorText: jobs.fieldErrors['maps_url'],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _quotaCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Kuota',
                border: const OutlineInputBorder(),
                errorText: jobs.fieldErrors['quota'],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: jobs.submitting ? null : _submit,
              child: jobs.submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Lowongan'),
            ),
          ],
        ),
      ),
    );
  }
}