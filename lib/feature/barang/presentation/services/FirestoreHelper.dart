import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mcc_inventory/feature/barang/presentation/services/PinjamanBarangService.dart';

class FirestoreHelper {
  static Future<void> savePinjamanData({
  required BuildContext context,
  required String namaEvent,
  required String ruangTujuan,
  required String ruangAsal,
  required String tanggalPeminjaman,
  required int jumlahPinjam,
  required List<Map<String, dynamic>> barangData,
  required String keterangan,
  }) async {
    try {
      String? userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception("User tidak ditemukan");

      DocumentSnapshot userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!userSnapshot.exists) throw Exception("Data user tidak ditemukan");

      String namaUser = userSnapshot['username'] ?? "Tidak diketahui";

      for (var item in barangData) {
        String namaBarang = item['nama_barang'] ?? "Tidak diketahui";
        String kodeBarang = item['kode_barang'] ?? "Tidak diketahui";

        String prefix = kodeBarang.replaceAll(RegExp(r'[^A-Za-z]'), '');
        String categoryId = await PinjamanBarangService.getCategoryId(prefix);
        String barangId = await PinjamanBarangService.getBarangId(categoryId, kodeBarang);

        // Simpan data pinjaman
        await PinjamanBarangService.savePinjamanToFirestore(
          categoryId: categoryId,
          barangId: barangId,
          namaUser: namaUser,
          namaBarang: namaBarang,
          kodeBarang: kodeBarang,
          namaEvent: namaEvent,
          ruangAsal: ruangAsal,
          ruangTujuan: ruangTujuan,
          tanggalPeminjaman: tanggalPeminjaman,
          uidUser: userId,
          jumlahPinjam: jumlahPinjam,
          keterangan: keterangan,
        );

        // Simpan ke history
        await FirebaseFirestore.instance.collection('history_barang').add({
          'barangId': barangId,
          'categoryId': categoryId,
          'kode_barang': kodeBarang,
          'nama_barang': namaBarang,
          'nama_event': namaEvent,
          'nama_user': namaUser,
          'uid_user': userId,
          'ruang_asal': ruangAsal,
          'ruang_tujuan': ruangTujuan,
          'tanggal_peminjaman': tanggalPeminjaman,
          'jumlah_pinjam': jumlahPinjam,
          'keterangan': keterangan,
          'timestamp': FieldValue.serverTimestamp(),
        });

        // Simpan notifikasi - PERBAIKAN DISINI
        await FirebaseFirestore.instance.collection('notifikasi').add({
          'nama_barang': namaBarang,
          'nama_event': namaEvent,
          'nama_user': namaUser,
          'status': 'Dipinjam',
          'timestamp': Timestamp.now(),
          'isRead': false,
        });
      }

      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(content: Text("Peminjaman berhasil disimpan!")),
      // );
      // Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Terjadi kesalahan: $e")),
      );
    }
  }
}
