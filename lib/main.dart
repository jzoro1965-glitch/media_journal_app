import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:video_player/video_player.dart';

// Pastikan inisialisasi Flutter dilakukan sebelum runApp
void main() {
  WidgetsFlutterBinding.ensureInitialized(); // Harus ada untuk video_player
  runApp(const MediaJournalApp());
}

class MediaJournalApp extends StatelessWidget {
  const MediaJournalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediaJournal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

// Enum untuk mengontrol mode halaman (Catatan, Kamera, Video)
enum PageMode { notes, camera, video }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  // Mode awal adalah Catatan
  PageMode mode = PageMode.notes;

  // --- NOTES (File I/O) ---
  late final TextEditingController notesController = TextEditingController();
  String _loadedText = ''; // Variabel untuk menyimpan teks yang dimuat

  // Getter untuk memproses teks yang dimuat menjadi List of Strings
  List<String> get lines => _loadedText.isEmpty
      ? const []
      : _loadedText.split('\n').where((e) => e.trim().isNotEmpty).toList();

  // Fungsi untuk mendapatkan objek File tempat catatan disimpan
  Future<File> notesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'notes.txt'));
  }

  // Fungsi untuk menyimpan teks dari controller ke file
  Future<void> saveNotes() async {
    final file = await notesFile();
    await file.writeAsString(notesController.text);
    
    // Pengecekan mounted (REVISI 1)
    if (!mounted) return; 

    // Tampilkan notifikasi
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tersimpan ke notes.txt')));
  }

  // Fungsi untuk memuat teks dari file
  Future<void> loadNotes() async {
    try {
      final file = await notesFile();
      if (await file.exists()) {
        final text = await file.readAsString();
        
        // Pengecekan mounted (REVISI 2)
        if (!mounted) return; 
        setState(() {
          _loadedText = text;
        });
      } else {
        
        // Pengecekan mounted (REVISI 3)
        if (!mounted) return; 
        setState(() {
          _loadedText = '';
        });
      }
    } catch (e) {
      
      // Pengecekan mounted (REVISI 4)
      if (!mounted) return; 
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat: $e')),
      );
    }
  }

  // Fungsi BARU untuk menghapus file catatan
  Future<void> deleteNotes() async {
    final file = await notesFile();
    if (await file.exists()) {
      await file.delete();
      
      if (!mounted) return;
      
      setState(() {
        _loadedText = '';
        notesController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan berhasil dihapus!')));
    } else {
      if (!mounted) return;
      notesController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada catatan yang tersimpan.')));
    }
  }

  // --- CAMERA (Image Picker + AnimatedSwitcher) ---
  final ImagePicker _picker = ImagePicker();
  File? pickedImage;

  // Memilih gambar dari galeri
  Future<void> pickFromGallery() async {
    final XFile? x = await _picker.pickImage(source: ImageSource.gallery);
    if (x != null) {
      
      // Pengecekan mounted (REVISI 5)
      if (!mounted) return; 
      setState(() => pickedImage = File(x.path));
    }
  }

  // Mengambil gambar dari kamera
  Future<void> pickFromCamera() async {
    final XFile? x = await _picker.pickImage(source: ImageSource.camera);
    if (x != null) {
      
      // Pengecekan mounted (REVISI 6)
      if (!mounted) return; 
      setState(() => pickedImage = File(x.path));
    }
  }
  
  // Fungsi BARU untuk membersihkan gambar yang dipilih
  void clearImage() {
    setState(() {
      pickedImage = null;
    });
  }

  // --- VIDEO (video_player) ---
  late final VideoPlayerController videoController;
  Future<void>? videoInit;

  @override
  void initState() {
    super.initState();
    // PERBAIKAN: Menggunakan networkUrl dan Uri.parse
    videoController = VideoPlayerController.networkUrl(
      Uri.parse('https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4'),
    );
    // Inisialisasi dan refresh state setelah inisialisasi selesai
    videoInit = videoController.initialize().then((_) {
      setState(() {});
    });
  }

  @override
  void dispose() {
    // Pastikan controller dihapus saat widget dibuang
    notesController.dispose();
    videoController.dispose();
    super.dispose();
  }

  // Fungsi pembantu untuk judul AppBar
  String titleForMode(PageMode mode) {
    switch (mode) {
      case PageMode.notes:
        return 'Catatan & File I/O';
      case PageMode.camera:
        return 'Kamera (Picker) & AnimatedSwitcher';
      case PageMode.video:
        return 'Media Player (Video)';
    }
  }

  // Fungsi pembantu untuk memilih widget body
  Widget _buildBody() {
    switch (mode) {
      case PageMode.notes:
        return _notesView();
      case PageMode.camera:
        return _cameraView();
      case PageMode.video:
        return _videoView();
    }
  }

  // Tampilan untuk Mode Catatan
  Widget _notesView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Input Teks
        TextField(
          controller: notesController,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Tulis catatan',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        // Tombol Simpan, Muat, dan Hapus
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: saveNotes,
              icon: const Icon(Icons.save),
              label: const Text('Simpan'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: loadNotes,
              icon: const Icon(Icons.download),
              label: const Text('Muat'),
            ),
            const SizedBox(width: 12),
            // TOMBOL HAPUS BARU
            TextButton.icon(
              onPressed: deleteNotes,
              icon: const Icon(Icons.delete, color: Colors.red),
              label: const Text('Hapus', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Judul Daftar Catatan
        const Text(
          'Daftar Catatan (ListView.builder):',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        // Daftar Catatan (ListView.builder)
        Expanded(
          child: lines.isEmpty
              ? const Center(child: Text('Belum ada catatan tersimpan.'))
              : ListView.builder(
                  itemCount: lines.length,
                  itemBuilder: (ctx, i) => ListTile(
                    leading: const Icon(Icons.note),
                    title: Text(lines[i]),
                  ),
                ),
        ),
      ],
    );
  }

  // Tampilan untuk Mode Kamera
  Widget _cameraView() {
    return Column(
      children: [
        // Area Tampilan Gambar dengan AnimatedSwitcher
        Expanded(
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              // Widget yang ditampilkan tergantung apakah ada gambar
              child: pickedImage == null
                  ? const Text('Belum ada gambar. \nAmbil dari kamera / pilih dari galeri.',
                      key: ValueKey('empty'), textAlign: TextAlign.center)
                  : Image.file(
                      pickedImage!,
                      key: ValueKey(pickedImage!.path), // Key wajib untuk AnimatedSwitcher
                      width: 260,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
        ),
        // Tombol Kamera, Galeri, dan Bersihkan
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: pickFromCamera,
              icon: const Icon(Icons.photo_camera),
              label: const Text('Kamera'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: pickFromGallery,
              icon: const Icon(Icons.photo_library),
              label: const Text('Galeri'),
            ),
            const SizedBox(width: 12),
            // TOMBOL BERSIHKAN BARU
            OutlinedButton.icon(
              onPressed: pickedImage != null ? clearImage : null,
              icon: const Icon(Icons.close),
              label: const Text('Bersihkan'),
            ),
          ],
        ),
      ],
    );
  }

  // Tampilan untuk Mode Video
  Widget _videoView() {
    return Column(
      children: [
        // Video Player
        FutureBuilder(
          future: videoInit, // Menunggu inisialisasi video
          builder: (ctx, snap) {
            if (snap.connectionState != ConnectionState.done) {
              // Tampilkan loading jika belum selesai
              return const Padding(
                padding: EdgeInsets.all(24.0),
                child: CircularProgressIndicator(),
              );
            }
            // Tampilkan video jika sudah selesai
            return AspectRatio(
              aspectRatio: videoController.value.aspectRatio,
              child: VideoPlayer(videoController),
            );
          },
        ),
        const SizedBox(height: 12),
        // Tombol Play/Pause
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: () {
                if (videoController.value.isPlaying) {
                  videoController.pause();
                } else {
                  videoController.play();
                }
                setState(() {}); // Refresh UI untuk update ikon/teks tombol
              },
              icon: Icon(videoController.value.isPlaying
                  ? Icons.pause
                  : Icons.play_arrow),
              label: Text(
                  videoController.value.isPlaying ? 'Pause' : 'Play'),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titleForMode(mode)),
        actions: [
          // PopupMenuButton untuk mengganti mode halaman
          PopupMenuButton<PageMode>(
            onSelected: (m) => setState(() => mode = m),
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                  value: PageMode.notes, child: Text('Catatan')),
              PopupMenuItem(
                  value: PageMode.camera, child: Text('Kamera')),
              PopupMenuItem(
                  value: PageMode.video, child: Text('Video')),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _buildBody(), // Menampilkan body sesuai mode
      ),
    );
  }
}