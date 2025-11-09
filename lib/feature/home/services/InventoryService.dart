import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<QuerySnapshot> getCategories() {
    return _firestore.collection('Category').snapshots();
  }

  Stream<QuerySnapshot> getItemsByCategory(String categoryId) {
    return _firestore.collection('Category').doc(categoryId).collection('barang').snapshots();
  }

  // Fungsi untuk mengambil semua barang tanpa filter kategori
  Stream<QuerySnapshot> getAllItems() {
    return _firestore.collectionGroup('barang').snapshots();
  }

  Stream<QuerySnapshot> getAllpeminjamanBarang() {
    return _firestore.collectionGroup('pinjaman_barang').snapshots();
  }

  Stream<QuerySnapshot> getHistoryByItem(String categoryId, String itemId) {
    return _firestore
        .collection('history_barang')
        .where('categoryId', isEqualTo: categoryId)
        .where('itemId', isEqualTo: itemId)
        .orderBy('timestamp', descending: true) // Menampilkan data terbaru di atas
        .snapshots();
  }

  // Fungsi untuk memperbarui status barang
  Future<void> updateItemStatus(String categoryId, String itemId, String newStatus) async {
    try {
      // Log untuk memeriksa nilai yang diterima
      print("Updating item status...");
      print("Category ID: $categoryId");
      print("Item ID: $itemId");
      print("New Status: $newStatus");

      // Mengupdate status barang di subkoleksi 'barang'
      await _firestore.collection('Category')
          .doc(categoryId)
          .collection('barang')
          .doc(itemId)
          .update({
        'status': newStatus,
      }); 
    } catch (e) {
      print("Error updating item status: $e"); // Log error
      throw Exception('Gagal memperbarui status: $e');
    }
  }
}