import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _sedangInisialisasi = true;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _siapkanKamera();
  }

  Future<void> _siapkanKamera() async {
    final status = await mintaIzinKamera();
    if (!mounted) return;

    if (status == StatusIzin.ditolak) {
      setState(() {
        _sedangInisialisasi = false;
        _pesanError = 'Izin kamera ditolak. Aktifkan izin untuk menggunakan pratinjau.';
      });
      return;
    }

    if (status == StatusIzin.ditolakPermanen) {
      setState(() {
        _sedangInisialisasi = false;
        _pesanError = 'Izin kamera ditolak permanen. Silakan buka Pengaturan aplikasi.';
      });
      return;
    }

    try {
      final daftarKamera = await availableCameras();
      if (daftarKamera.isEmpty) {
        setState(() {
          _sedangInisialisasi = false;
          _pesanError = 'Tidak ada kamera yang tersedia pada perangkat ini.';
        });
        return;
      }

      // Pilih kamera belakang jika tersedia
      final kameraBelakang = daftarKamera.firstWhere(
        (k) => k.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) return;

      setState(() {
        _controller = controller;
        _sedangInisialisasi = false;
      });
    } catch (e) {
      setState(() {
        _sedangInisialisasi = false;
        _pesanError = 'Gagal memuat kamera: $e';
      });
    }
  }

  Future<void> _ambilFoto() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_controller!.value.isTakingPicture) return;

    try {
      final XFile hasil = await _controller!.takePicture();
      if (!mounted) return;

      context
          .read<DokumentasiProvider>()
          .tambahFoto(FotoDokumentasi.dariPath(hasil.path));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto berhasil disimpan ke galeri')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: _buildBody(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: (_controller != null && _controller!.value.isInitialized)
          ? FloatingActionButton(
              onPressed: _ambilFoto,
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple,
              child: const Icon(Icons.camera_alt),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_sedangInisialisasi) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_pesanError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.no_photography, size: 64, color: Colors.white70),
              const SizedBox(height: 16),
              Text(
                _pesanError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              if (_pesanError!.contains('permanen'))
                ElevatedButton(
                  onPressed: bukaPengaturanAplikasi,
                  child: const Text('Buka Pengaturan'),
                ),
            ],
          ),
        ),
      );
    }

    return Center(child: CameraPreview(_controller!));
  }
}