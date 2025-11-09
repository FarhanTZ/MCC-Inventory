import 'package:cloud_firestore/cloud_firestore.dart';

class PinjamanBarangService {
  static Future<String> getCategoryId(String prefix) async {
    final snapshot = await FirebaseFirestore.instance.collection('Category').get();
    for (var doc in snapshot.docs) {
      if (doc.id.toUpperCase() == prefix.toUpperCase()) {
        return doc.id;
      }
    }
    throw Exception("Kategori tidak ditemukan untuk prefix: $prefix");
  }

  static Future<String> getBarangId(String categoryId, String kodeBarang) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('Category')
        .doc(categoryId)
        .collection('barang')
        .get();
    for (var doc in snapshot.docs) {
      if (doc['kode_barang'] == kodeBarang) {
        return doc.id;
      }
    }
    throw Exception("Barang tidak ditemukan untuk kode: $kodeBarang");
  }

  static Future<String?> getBarangStatus(String categoryId, String kodeBarang) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('Category')
        .doc(categoryId)
        .collection('barang')
        .where('kode_barang', isEqualTo: kodeBarang)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final barangData = snapshot.docs.first.data();
      return barangData['status'] as String?;
    }

    // Jika barang tidak ditemukan, bisa dianggap tidak tersedia.
    // Atau lemparkan exception, tergantung logika bisnis yang diinginkan.
    // Di sini kita return null untuk menandakan tidak ditemukan.
    return null;
  }

  static Future<Map<String, dynamic>?> getBarangDetails(String categoryId, String kodeBarang) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('Category')
        .doc(categoryId)
        .collection('barang')
        .where('kode_barang', isEqualTo: kodeBarang)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final barangDoc = snapshot.docs.first;
      return barangDoc.data();
    }

    return null;
  }

  static Future<void> savePinjamanToFirestore({
    required String categoryId,
    required String barangId,
    required String namaUser,
    required String namaBarang,
    required String kodeBarang,
    required String namaEvent,
    required String ruangAsal,
    required String ruangTujuan,
    required String tanggalPeminjaman,
    required String uidUser,
    required int jumlahPinjam,
    required String keterangan,
  }) async {
    final barangRef = FirebaseFirestore.instance
        .collection('Category')
        .doc(categoryId)
        .collection('barang')
        .doc(barangId);

    DocumentSnapshot barangDoc = await barangRef.get();
    if (barangDoc.exists) {
      Map<String, dynamic> barangData = barangDoc.data() as Map<String, dynamic>;
      int currentStock = barangData['stock'] ?? 0;

      if (currentStock < jumlahPinjam) {
        throw Exception("Stok tidak mencukupi untuk peminjaman.");
      }

      int newStock = currentStock - jumlahPinjam;
      await barangRef.update({
        'stock': newStock,
      });
    }

    // Simpan data peminjaman ke subcollection
    await barangRef.collection('pinjaman').add({
      'nama_user': namaUser,
      'nama_barang': namaBarang,
      'kode_barang': kodeBarang,
      'nama_event': namaEvent,
      'ruang_asal': ruangAsal,  
      'ruang_tujuan': ruangTujuan,
      'tanggal_peminjaman': tanggalPeminjaman,
      'uid_user': uidUser,
      'itemId' :barangId,
      'jumlah_pinjam': jumlahPinjam,
      'keterangan': keterangan,
      'created_at': FieldValue.serverTimestamp(),
    });
  }
}
