import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

enum OpsiUrut { terbaru, terlama, judulAZ, judulZA }

class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  // State Latihan 2: Seleksi banyak foto
  final Set<String> _idTerpilih = {};
  bool get _modeSeleksi => _idTerpilih.isNotEmpty;

  // State Latihan 3: Filter & Pengurutan
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  OpsiUrut _opsiUrut = OpsiUrut.terbaru;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  List<FotoDokumentasi> _filterDanUrutkan(List<FotoDokumentasi> asli) {
    // Salin daftar agar tidak mengubah daftar asli di provider
    List<FotoDokumentasi> hasil = asli.where((foto) {
      if (_kataKunci.isEmpty) return true;
      return foto.judul.toLowerCase().contains(_kataKunci.toLowerCase());
    }).toList();

    switch (_opsiUrut) {
      case OpsiUrut.terbaru:
        hasil.sort((a, b) => b.waktuAmbil.compareTo(a.waktuAmbil));
        break;
      case OpsiUrut.terlama:
        hasil.sort((a, b) => a.waktuAmbil.compareTo(b.waktuAmbil));
        break;
      case OpsiUrut.judulAZ:
        hasil.sort((a, b) => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()));
        break;
      case OpsiUrut.judulZA:
        hasil.sort((a, b) => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()));
        break;
    }
    return hasil;
  }

  void _alihSeleksi(String id) {
    setState(() {
      if (_idTerpilih.contains(id)) {
        _idTerpilih.remove(id);
      } else {
        _idTerpilih.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<DokumentasiProvider>().sedangMemuat;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _modeSeleksi
              ? '${_idTerpilih.length} terpilih'
              : 'Dokumentasi Lapangan',
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        leading: _modeSeleksi
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _idTerpilih.clear()),
              )
            : null,
        actions: _modeSeleksi
            ? [
                // Jika hanya 1 foto terpilih, sediakan tombol Ubah Judul (Latihan 1)
                if (_idTerpilih.length == 1)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Ubah Judul',
                    onPressed: () {
                      final provider = context.read<DokumentasiProvider>();
                      final id = _idTerpilih.first;
                      final foto = provider.daftarFoto.firstWhere((f) => f.id == id);
                      setState(() => _idTerpilih.clear());
                      _tampilkanDialogUbahJudul(context, provider, foto);
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus Terpilih',
                  onPressed: () => _konfirmasiHapusBanyak(context),
                ),
              ]
            : [
                // Menu Pengurutan (Latihan 3)
                PopupMenuButton<OpsiUrut>(
                  icon: const Icon(Icons.sort),
                  tooltip: 'Urutkan',
                  onSelected: (nilai) => setState(() => _opsiUrut = nilai),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: OpsiUrut.terbaru,
                      child: Text('Terbaru'),
                    ),
                    PopupMenuItem(
                      value: OpsiUrut.terlama,
                      child: Text('Terlama'),
                    ),
                    PopupMenuItem(
                      value: OpsiUrut.judulAZ,
                      child: Text('Judul A–Z'),
                    ),
                    PopupMenuItem(
                      value: OpsiUrut.judulZA,
                      child: Text('Judul Z–A'),
                    ),
                  ],
                ),
              ],
      ),
      body: Consumer<DokumentasiProvider>(
        builder: (context, provider, child) {
          if (provider.kosong) return const EmptyState();

          final daftarTampil = _filterDanUrutkan(provider.daftarFoto);

          return Column(
            children: [
              // Kolom Pencarian (Latihan 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _cariController,
                  decoration: InputDecoration(
                    hintText: 'Cari judul foto...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _kataKunci.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _cariController.clear();
                              setState(() => _kataKunci = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                  onChanged: (nilai) => setState(() => _kataKunci = nilai),
                ),
              ),
              Expanded(
                child: daftarTampil.isEmpty
                    ? const Center(child: Text('Foto tidak ditemukan'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: daftarTampil.length,
                        itemBuilder: (context, indeks) {
                          final foto = daftarTampil[indeks];
                          return _itemGaleri(context, provider, foto);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed:
            sedangMemuat ? null : () => _tampilkanPilihanSumber(context),
        tooltip: 'Tambah foto',
        child: sedangMemuat
            ? const CircularProgressIndicator()
            : const Icon(Icons.add_a_photo),
      ),
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    final terpilih = _idTerpilih.contains(foto.id);

    return Dismissible(
      key: ValueKey(foto.id),
      direction:
          _modeSeleksi ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: FotoCard(
        foto: foto,
        modeSeleksi: _modeSeleksi,
        terpilih: terpilih,
        onTap: () {
          if (_modeSeleksi) {
            _alihSeleksi(foto.id);
          } else {
            _bukaDetail(context, foto);
          }
        },
        onLongPress: () => _alihSeleksi(foto.id),
      ),
    );
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  // Dialog Ubah Judul (Latihan 1)
  Future<void> _tampilkanDialogUbahJudul(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) async {
    final controller = TextEditingController(text: foto.judul);
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ubah Judul Foto'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Judul baru',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              final teks = controller.text.trim();
              if (teks.isNotEmpty) {
                Navigator.of(dialogContext).pop(teks);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (judulBaru != null && judulBaru.isNotEmpty) {
      provider.ubahJudul(foto.id, judulBaru);
    }
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  Future<void> _konfirmasiHapusBanyak(BuildContext context) async {
    final jumlah = _idTerpilih.length;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto Terpilih'),
        content: Text('Hapus $jumlah foto yang dipilih dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin == true && mounted) {
      context.read<DokumentasiProvider>().hapusBanyak(Set.from(_idTerpilih));
      setState(() => _idTerpilih.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$jumlah foto berhasil dihapus')),
      );
    }
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera (image_picker)'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera),
              title: const Text('Pratinjau Kamera Langsung (camera)'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status =
        dariKamera ? await mintaIzinKamera() : StatusIzin.diizinkan;

    if (!context.mounted) return;

    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }

    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}