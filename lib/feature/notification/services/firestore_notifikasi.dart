import 'package:cloud_firestore/cloud_firestore.dart';


class FirestoreNotifikasi {
  final CollectionReference _notifikasiRef =
      FirebaseFirestore.instance.collection('notifikasi');

  Future<void> tambahNotifikasi({
    required String namaEvent,
    required String namaUser,
    required String status,
    required String namaBarang,
  }) async {
    try {
      await _notifikasiRef.add({
        'nama_event': namaEvent,
        'nama_user': namaUser,
        'status': status,
        'nama_barang': namaBarang,
        'timestamp': Timestamp.now(), 
        'isRead': false,
      });
    } catch (e) {
      print('Gagal menambahkan notifikasi: $e');
      rethrow;
    }
  }

  Stream<QuerySnapshot> ambilNotifikasi() {
    return _notifikasiRef.orderBy('timestamp', descending: true).snapshots();
  }

  Future<void> hapusNotifikasi(String docId) async {
    try {
      await _notifikasiRef.doc(docId).delete();
    } catch (e) {
      print('Gagal menghapus notifikasi: $e');
      rethrow;
    }
  }
}
