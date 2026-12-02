import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/court.dart';
import '../../models/facility.dart';
import '../../providers/court_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/court_image.dart';

/// Kelola Lapangan — CRUD master table `courts` (admin).
/// Create: FAB tambah • Read: daftar lapangan • Update: ikon edit •
/// Delete: ikon hapus (dengan konfirmasi).
class AdminCourtsScreen extends StatelessWidget {
  const AdminCourtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final courts = context.watch<CourtProvider>().courts;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCourtForm(context),
        backgroundColor: PadelGoColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Lapangan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Kelola Lapangan',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: PadelGoColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tambah, ubah, atau hapus data lapangan (tabel master courts).',
            style: TextStyle(
              fontSize: 13.5,
              color: PadelGoColors.textSecondary,
            ),
          ),
          const SizedBox(height: 22),
          if (courts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Text(
                  'Belum ada lapangan.',
                  style: TextStyle(color: PadelGoColors.textSecondary),
                ),
              ),
            )
          else
            for (final court in courts) _CourtAdminCard(court: court),
        ],
      ),
    );
  }

  /// Buka form tambah (court null) atau edit (court terisi).
  static Future<void> showCourtForm(BuildContext context,
      {Court? court}) {
    return showDialog<void>(
      context: context,
      builder: (_) => _CourtFormDialog(court: court),
    );
  }

  /// Dialog konfirmasi hapus lapangan.
  static void confirmDelete(BuildContext context, Court court) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lapangan?'),
        content: Text(
          '"${court.name}" beserta seluruh riwayat booking-nya akan '
          'dihapus permanen dari database. Tindakan ini tidak bisa '
          'diurungkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () async {
              final ok = await context
                  .read<CourtProvider>()
                  .deleteCourt(court.id);
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Lapangan "${court.name}" dihapus.'
                        : 'Gagal menghapus lapangan.'),
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
  }
}

/// Kartu lapangan di halaman admin — info + aksi edit/hapus.
class _CourtAdminCard extends StatelessWidget {
  const _CourtAdminCard({required this.court});

  final Court court;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PadelGoColors.divider),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CourtImage(
              colors: court.galleryColors.isNotEmpty
                  ? court.galleryColors.first
                  : AppConstants.defaultGalleryColors.first,
              asset: court.assetImages.firstOrNull,
              width: 48,
              height: 48,
              iconSize: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  court.name,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: PadelGoColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${court.category} • ${Formatters.rupiah(court.pricePerHour)}/jam • '
                  '${court.facilities.length} fasilitas',
                  style: const TextStyle(
                    fontSize: 12,
                    color: PadelGoColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  court.address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: PadelGoColors.textHint,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit Lapangan',
            icon: const Icon(Icons.edit_outlined,
                size: 20, color: PadelGoColors.primary),
            onPressed: () => AdminCourtsScreen.showCourtForm(context,
                court: court),
          ),
          IconButton(
            tooltip: 'Hapus Lapangan',
            icon: const Icon(Icons.delete_outline,
                size: 20, color: Color(0xFFDC2626)),
            onPressed: () =>
                AdminCourtsScreen.confirmDelete(context, court),
          ),
        ],
      ),
    );
  }
}

/// Dialog form tambah/edit lapangan — semua field tabel `courts`.
class _CourtFormDialog extends StatefulWidget {
  const _CourtFormDialog({this.court});

  final Court? court;

  @override
  State<_CourtFormDialog> createState() => _CourtFormDialogState();
}

class _CourtFormDialogState extends State<_CourtFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _rating;
  late final TextEditingController _reviews;
  late final TextEditingController _distance;
  late final TextEditingController _imageAsset;
  late String _category;
  late Set<Facility> _facilities;
  bool _saving = false;
  String? _error;

  static const _categories = ['Indoor', 'Outdoor', 'Premium'];

  @override
  void initState() {
    super.initState();
    final c = widget.court;
    _name = TextEditingController(text: c?.name ?? '');
    _address = TextEditingController(text: c?.address ?? '');
    _price =
        TextEditingController(text: (c?.pricePerHour ?? 150000).round().toString());
    _description = TextEditingController(text: c?.description ?? '');
    _rating =
        TextEditingController(text: (c?.rating ?? 4.9).toStringAsFixed(1));
    _reviews =
        TextEditingController(text: (c?.reviewCount ?? 0).toString());
    _distance =
        TextEditingController(text: (c?.distanceKm ?? 0).toStringAsFixed(1));
    _imageAsset =
        TextEditingController(text: c?.assetImages.firstOrNull ?? '');
    _category = c?.category ?? 'Premium';
    _facilities = {...?c?.facilities};
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _price.dispose();
    _description.dispose();
    _rating.dispose();
    _reviews.dispose();
    _distance.dispose();
    _imageAsset.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final price = double.tryParse(_price.text) ?? 0;
    if (_name.text.trim().isEmpty ||
        _address.text.trim().isEmpty ||
        price <= 0) {
      setState(() => _error =
          'Nama, alamat, dan harga per jam wajib diisi dengan benar.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final courts = context.read<CourtProvider>();
    final ok = widget.court == null
        ? await courts.createCourt(
            name: _name.text.trim(),
            address: _address.text.trim(),
            pricePerHour: price,
            category: _category,
            description: _description.text.trim(),
            rating: double.tryParse(_rating.text) ?? 4.9,
            reviewCount: int.tryParse(_reviews.text) ?? 0,
            distanceKm: double.tryParse(_distance.text) ?? 0,
            facilities: _facilities.toList(),
            imageAsset: _imageAsset.text.trim().isEmpty
                ? AppConstants.courtImageAsset
                : _imageAsset.text.trim(),
          )
        : await courts.updateCourt(
            Court(
              id: widget.court!.id,
              name: _name.text.trim(),
              address: _address.text.trim(),
              pricePerHour: price,
              category: _category,
              description: _description.text.trim(),
              rating: double.tryParse(_rating.text) ?? 4.9,
              reviewCount: int.tryParse(_reviews.text) ?? 0,
              distanceKm: double.tryParse(_distance.text) ?? 0,
              facilities: _facilities.toList(),
              galleryColors: AppConstants.defaultGalleryColors,
              assetImages: [
                _imageAsset.text.trim().isEmpty
                    ? AppConstants.courtImageAsset
                    : _imageAsset.text.trim(),
              ],
            ),
          );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.court == null
              ? 'Lapangan "${_name.text.trim()}" ditambahkan.'
              : 'Lapangan diperbarui.'),
        ),
      );
    } else {
      setState(() => _error = 'Gagal menyimpan — periksa koneksi & izin admin.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.court == null
          ? 'Tambah Lapangan'
          : 'Edit ${widget.court!.name}'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(_name, 'Nama Lapangan *', hint: 'cth: PadelGo Court B'),
              _field(_address, 'Alamat *',
                  hint: 'Jl. ...', maxLines: 2),
              Row(
                children: [
                  Expanded(
                    child: _field(_price, 'Harga/Jam (Rp) *',
                        keyboardType: TextInputType.number,
                        digitsOnly: true),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(_distance, 'Jarak (km)',
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true)),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _field(_rating, 'Rating (0-5)',
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _field(_reviews, 'Jumlah Ulasan',
                        keyboardType: TextInputType.number, digitsOnly: true),
                  ),
                ],
              ),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  fillColor: PadelGoColors.background,
                ),
                items: [
                  for (final c in _categories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) =>
                    setState(() => _category = v ?? 'Premium'),
              ),
              const SizedBox(height: 12),
              _field(_description, 'Deskripsi', hint: 'Deskripsi lapangan',
                  maxLines: 3),
              _field(_imageAsset, 'Path Foto (asset)',
                  hint: AppConstants.courtImageAsset),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Fasilitas',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: PadelGoColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final f in Facility.values)
                    FilterChip(
                      label: Text(f.label,
                          style: const TextStyle(fontSize: 11.5)),
                      selected: _facilities.contains(f),
                      selectedColor: PadelGoColors.primarySoft,
                      checkmarkColor: PadelGoColors.primary,
                      onSelected: (sel) => setState(() =>
                          sel ? _facilities.add(f) : _facilities.remove(f)),
                    ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined, size: 18),
          label: Text(widget.court == null ? 'Tambah' : 'Simpan'),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    bool digitsOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters:
            digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          fillColor: PadelGoColors.background,
        ),
      ),
    );
  }
}
