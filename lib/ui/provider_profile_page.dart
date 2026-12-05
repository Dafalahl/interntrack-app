import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/interntrack_repository.dart';
import '../data/models.dart';

class ProviderProfilePage extends StatefulWidget {
  const ProviderProfilePage({
    super.key,
    this.providerId,
    this.isEditable = false,
  });

  final int? providerId;
  final bool isEditable;

  @override
  State<ProviderProfilePage> createState() => _ProviderProfilePageState();
}

class _ProviderProfilePageState extends State<ProviderProfilePage> {
  bool _loading = true;
  bool _saving = false;
  bool _uploadingPhoto = false;
  String? _error;
  ProviderProfile? _profile;
  String? _photoUrl;

  final _formKey = GlobalKey<FormState>();
  final _companyCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _mapsCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _industryCtrl.dispose();
    _descCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _mapsCtrl.dispose();
    _websiteCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = context.read<InternTrackRepository>();
      final profile = widget.isEditable
          ? await repo.fetchMyProviderProfile()
          : await repo.fetchProviderProfile(widget.providerId!);
      _profile = profile;
      _photoUrl = profile.photoUrl;
      _companyCtrl.text = profile.companyName;
      _industryCtrl.text = profile.industry ?? '';
      _descCtrl.text = profile.description ?? '';
      _addressCtrl.text = profile.address ?? '';
      _cityCtrl.text = profile.city ?? '';
      _mapsCtrl.text = profile.mapsUrl ?? '';
      _websiteCtrl.text = profile.website ?? '';
      _phoneCtrl.text = profile.contactPhone ?? '';
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final repo = context.read<InternTrackRepository>();
      final updated = await repo.updateMyProviderProfile(
        ProviderProfile(
          userId: _profile?.userId ?? 0,
          companyName: _companyCtrl.text.trim(),
          industry: _industryCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          mapsUrl: _mapsCtrl.text.trim(),
          website: _websiteCtrl.text.trim(),
          contactPhone: _phoneCtrl.text.trim(),
        ),
      );
      _profile = updated;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil perusahaan berhasil disimpan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      final repo = context.read<InternTrackRepository>();
      final url = await repo.uploadProfilePhoto(
        '/provider/profile/photo',
        bytes,
        picked.name,
      );
      if (!mounted) return;
      setState(() => _photoUrl = url);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal unggah foto: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _copyMapsUrl(String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link Google Maps disalin ke clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditable ? 'Profil Perusahaan' : 'Profil Mitra'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: widget.isEditable ? _buildEditForm() : _buildReadOnly(),
                    ),
                  ),
                ),
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: const Color(0xFFEFF6FF),
                  backgroundImage: (_photoUrl != null && _photoUrl!.isNotEmpty)
                      ? NetworkImage(_photoUrl!)
                      : null,
                  child: (_photoUrl == null || _photoUrl!.isEmpty)
                      ? const Icon(Icons.business, size: 44, color: Color(0xFF1E3A8A))
                      : null,
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _uploadingPhoto ? null : _pickAndUploadPhoto,
                  icon: _uploadingPhoto
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text(_uploadingPhoto ? 'Mengunggah...' : 'Ubah Foto / Logo'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _companyCtrl,
            decoration: const InputDecoration(labelText: 'Nama Perusahaan *'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama perusahaan wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _industryCtrl,
            decoration: const InputDecoration(
              labelText: 'Bidang Industri',
              hintText: 'Contoh: Teknologi Informasi, Manufaktur, Keuangan',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Tentang Perusahaan',
              hintText: 'Jelaskan profil singkat perusahaan...',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _cityCtrl,
            decoration: const InputDecoration(
              labelText: 'Kota / Daerah',
              hintText: 'Contoh: Magelang, Yogyakarta',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Alamat Lengkap'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _mapsCtrl,
            decoration: const InputDecoration(
              labelText: 'Link Google Maps (Opsional)',
              hintText: 'https://maps.google.com/...',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _websiteCtrl,
            decoration: const InputDecoration(
              labelText: 'Website (Opsional)',
              hintText: 'https://perusahaan.com',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Kontak / Telepon (Opsional)'),
            validator: (v) {
              if (v != null && v.trim().isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(v.trim())) {
                return 'Nomor telepon harus berupa angka';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Simpan Profil'),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnly() {
    final p = _profile!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 110,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1E3A8A), Color(0xFF0284C7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    bottom: -36,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 72,
                          height: 72,
                          color: const Color(0xFFEFF6FF),
                          child: (p.photoUrl != null && p.photoUrl!.isNotEmpty)
                              ? Image.network(p.photoUrl!, fit: BoxFit.cover)
                              : const Icon(Icons.business, size: 36, color: Color(0xFF1E3A8A)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 44),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.companyName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (p.city != null && p.city!.isNotEmpty)
                          Text(
                            p.city!,
                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                          ),
                        if (p.city != null &&
                            p.city!.isNotEmpty &&
                            p.industry != null &&
                            p.industry!.isNotEmpty)
                          const Text('•', style: TextStyle(color: Color(0xFF94A3B8))),
                        if (p.industry != null && p.industry!.isNotEmpty)
                          Text(
                            p.industry!,
                            style: const TextStyle(
                              color: Color(0xFF0284C7),
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                    if ((p.mapsUrl != null && p.mapsUrl!.isNotEmpty) ||
                        (p.website != null && p.website!.isNotEmpty)) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (p.mapsUrl != null && p.mapsUrl!.isNotEmpty)
                            FilledButton.icon(
                              onPressed: () => _copyMapsUrl(p.mapsUrl!),
                              icon: const Icon(Icons.map_outlined, size: 16),
                              label: const Text('Salin Link Maps'),
                            ),
                          if (p.website != null && p.website!.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: p.website!));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Website disalin ke clipboard.')),
                                );
                              },
                              icon: const Icon(Icons.language_outlined, size: 16),
                              label: const Text('Salin Website'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (p.description != null && p.description!.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tentang Perusahaan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p.description!,
                    style: const TextStyle(color: Color(0xFF334155), height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail & Kontak',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (p.address != null && p.address!.isNotEmpty)
                  _infoRow(Icons.location_on_outlined, 'Alamat', p.address!),
                if (p.contactPhone != null && p.contactPhone!.isNotEmpty)
                  _infoRow(Icons.phone_outlined, 'Kontak', p.contactPhone!),
                if (p.website != null && p.website!.isNotEmpty)
                  _infoRow(Icons.language_outlined, 'Website', p.website!),
                if (p.email != null && p.email!.isNotEmpty)
                  _infoRow(Icons.email_outlined, 'Email', p.email!),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF64748B)),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(color: Color(0xFF0F172A), fontSize: 14),
                children: [
                  TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
