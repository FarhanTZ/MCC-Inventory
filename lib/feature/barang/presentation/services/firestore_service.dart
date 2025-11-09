import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class FirestoreService {
  // Gunakan IconData untuk menyimpan ikon material
  static final Map<String, IconData> categoryIcons = {
    'KH': Icons.cable, // Ikon kabel
    'KO': Icons.outlet, // Ikon outlet
    'Pro': Icons.video_camera_front, // Ikon proyektor
    'DIGSI': Icons.signpost, // Ikon tanda
    'MTV': Icons.tv, // Ikon TV mobile
    'TVD': Icons.personal_video, // Ikon TV digital
    'VIDPOS': Icons.videocam, // Ikon videotron
    'VIDHELL': Icons.electric_bolt, // Ikon khusus videotron hell
    'SCPR': Icons.screen_search_desktop, // Ikon layar proyektor
  };
  

  static final Map<String, String> categoryNames = {
    'KH': 'Kabel HDMI',
    'KO': 'Kabel Olor',
    'Pro': 'Proyektor',
    'DIGSI': 'Digital Sign',
    'MTV': 'Mobile TV',
    'TVD': 'TV Digital',
    'VIDPOS': 'VideotronPos',
    'VIDHELL': 'Videotron Hall',
    'SCPR': 'Screen Proyektor',
  };

  // Menghasilkan kode unik berdasarkan kategori
  static Future<String> getKodeUnik(String prefix) async {
    final docRef =
        FirebaseFirestore.instance.collection('Category').doc(prefix);

    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);

      int newCount = 1;
      if (snapshot.exists && snapshot.data() != null) {
        newCount = (snapshot.data()!['count'] ?? 0) + 1;
      }

      // Simpan nama kategori dan icon name dalam dokumen kategori
      transaction.set(
          docRef,
          {
            'count': newCount,
            'name': categoryNames[prefix] ?? 'Unknown',
            'icon_name': categoryIcons[prefix].toString(), // Simpan nama ikon
          },
          SetOptions(merge: true));

      return prefix + newCount.toString().padLeft(3, '0');
    }).catchError((error) {
      throw Exception("Gagal mendapatkan kode unik: $error");
    });
  }

  // Method untuk mengambil ikon kategori
  static IconData? getCategoryIcon(String kategori) {
    return categoryIcons[kategori];
  }

  // Method untuk membuat widget ikon
  static Widget getCategoryIconWidget(String kategori,
      {double size = 24, Color? color}) {
    final icon = getCategoryIcon(kategori);
    return icon != null
        ? Icon(icon, size: size, color: color)
        : Icon(Icons.category,
            size: size, color: color); // Default ikon jika tidak ditemukan
  }

  // Menyimpan barang ke subkoleksi berdasarkan kategori
  static Future<void> simpanBarang(
    String kategori,
    String nama,
    String deskripsi,
    String ruangan,
    int jumlah,
  ) async {
    if (!categoryNames.containsKey(kategori)) {
      throw Exception("Kategori tidak valid");
    }

    if (jumlah <= 0) {
      throw Exception("Jumlah barang harus lebih dari 0");
    }

    try {
      // 1. Ambil satu kode unik untuk grup barang ini
      String kodeBarang = await getKodeUnik(kategori);

      // 2. Ambil informasi lantai dari koleksi `ruangan`
      var ruanganSnapshot = await FirebaseFirestore.instance
          .collection('ruangan')
          .where('nama', isEqualTo: ruangan)
          .limit(1)
          .get();

      if (ruanganSnapshot.docs.isEmpty) {
        throw Exception("Ruangan tidak ditemukan!");
      }

      int lantai =
          ruanganSnapshot.docs.first['lantai']; // Ambil lantai dari ruangan

      // 3. Simpan satu dokumen barang dengan informasi stok
      await FirebaseFirestore.instance
          .collection('Category')
          .doc(kategori)
          .collection('barang') // Subkoleksi
          .add({
        'nama_barang': nama,
        'kode_barang': kodeBarang,
        'deskripsi': deskripsi,
        'ruangan_asal': ruangan,
        'lantai': lantai, // Tambahkan informasi lantai
        'status': 'available', // Status default
        'stock': jumlah, // Simpan jumlah sebagai stok
        'created_at': Timestamp.now(), // Format yang sesuai untuk Firestore
      });

      print("Barang berhasil disimpan dengan kode: $kodeBarang dan stok: $jumlah");
    } catch (e) {
      throw Exception("Gagal menyimpan barang: $e");
    }
  }
}
