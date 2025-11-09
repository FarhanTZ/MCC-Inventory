import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HistoryPage extends StatefulWidget {
  final String categoryId;
  final String itemId;

  const HistoryPage({
    super.key,
    required this.categoryId,
    required this.itemId,
  });

  @override
  _HistoryPageState createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  DateTime? selectedDate;

  Stream<QuerySnapshot> getHistoryByItem() {
    Query query = FirebaseFirestore.instance
        .collection('history_peminjaman')
        .where('itemId', isEqualTo: widget.itemId);

    if (selectedDate != null) {
      String formattedDate = DateFormat('d/M/yyyy').format(selectedDate!);
      query = query.where('tanggal_peminjaman', isEqualTo: formattedDate);
    }

    return query.snapshots();
  }

  Stream<QuerySnapshot> getTotalHistoryPerItem() {
    return FirebaseFirestore.instance
        .collection('history_peminjaman')
        .where('itemId', isEqualTo: widget.itemId)
        .snapshots();
  }


  Future<void> _pickDate(BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0, // Menghilangkan efek abu-abu saat scroll
        iconTheme: const IconThemeData(color: Color(0xFF001A72)),
        // title: StreamBuilder<QuerySnapshot>(
        //   stream: getHistoryByItem(),
        //   builder: (context, snapshot) {
        //     if (snapshot.hasError) {
        //       return const Text("Terjadi kesalahan saat memuat data.");
        //     }
        //     if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
        //       return const Text("Tidak ada data peminjaman.");
        //     }

        //     var firstDoc = snapshot.data!.docs.first;
        //     var data = firstDoc.data() as Map<String, dynamic>;
        //     String namaBarang = data['nama_barang'] ?? 'Tidak Diketahui';
        //     String kodeBarang = data['kode_barang'] ?? '-';

        //     return Padding(
        //       padding: const EdgeInsets.only(bottom: 8),
        //       child: Text(
        //         "$namaBarang - $kodeBarang",
        //         style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
        //       ),
        //     );
        //   },
        // ),

      ),

      backgroundColor: Colors.white,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Riwayat Peminjaman",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _pickDate(context),
                      icon: Icon(
                        Icons.filter_list,
                        color: selectedDate == null ? Color(0xFF001A72) : Colors.white,
                      ),
                      label: const Text("Filter"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedDate == null ? Colors.white : Color(0xFF001A72),
                        foregroundColor: selectedDate == null ? Colors.black : Colors.white,
                        side: const BorderSide(color: Color(0xFF001A72), width: 1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8), // Jarak antara teks dan data barang
                StreamBuilder<QuerySnapshot>(
                  stream: getHistoryByItem(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Text("Terjadi kesalahan saat memuat data.");
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Text("Tidak ada data peminjaman.");
                    }

                    var firstDoc = snapshot.data!.docs.first;
                    var data = firstDoc.data() as Map<String, dynamic>;
                    String namaBarang = data['nama_barang'] ?? 'Tidak Diketahui';
                    String kodeBarang = data['kode_barang'] ?? '-';

                    return Padding(
                      padding: const EdgeInsets.only(top: 0),
                      child: Text(
                        "$namaBarang - $kodeBarang",
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),

          ),
          if (selectedDate != null)
            Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Color(0xFF001A72), width: 1),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold), // Gaya default
                      children: [
                        const TextSpan(
                          text: "Menampilkan data untuk tanggal: ",
                          style: TextStyle(color: Color(0xFF001A72)), // Warna biru untuk teks awal
                        ),
                        TextSpan(
                          text: DateFormat('dd MMM yyyy').format(selectedDate!), 
                          style: const TextStyle(color: Colors.black), // Warna hitam untuk tanggal
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.clear, color: Color(0xFF001A72)),
                    onPressed: () {
                      setState(() {
                        selectedDate = null;
                      });
                    },
                  )
                ],
              ),
            ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: getTotalHistoryPerItem(), // Stream total peminjaman per barang
              builder: (context, totalSnapshot) {
                int totalDataPerItem = totalSnapshot.hasData ? totalSnapshot.data!.docs.length : 0;

                return StreamBuilder<QuerySnapshot>(
                  stream: getHistoryByItem(), // Stream untuk data yang difilter
                  builder: (context, filteredSnapshot) {
                    if (filteredSnapshot.hasError) {
                      return const Center(child: Text("Terjadi kesalahan saat memuat data."));
                    }

                    var filteredDocs = filteredSnapshot.data?.docs ?? [];

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 4),
                          child: Align(
                            alignment: Alignment.centerLeft, 
                            child: Text(
                              selectedDate == null
                                  ? "Total keseluruhan: $totalDataPerItem"
                                  : "Total data ditemukan: ${filteredDocs.length}",
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.normal, color: Colors.black),
                            ),
                          ),
                        ),
                        Expanded(
                          child: filteredDocs.isEmpty
                              ? const Center(child: Text("Tidak ada riwayat peminjaman"))
                              : ListView.builder(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: filteredDocs.length,
                                  itemBuilder: (context, index) {
                                    var history = filteredDocs[index].data() as Map<String, dynamic>;

                                    return Card(
                                      color: Colors.white,
                                      elevation: 3,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: BorderSide(color: Color(0xFF001A72), width: 1),
                                      ),
                                      margin: const EdgeInsets.only(bottom: 16),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      const Text(
                                                        "Peminjam",
                                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                                                      ),
                                                      Text(
                                                        history['nama_user'] ?? 'Tidak Diketahui',
                                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.end,
                                                  children: [
                                                    const Text(
                                                      "Tanggal Peminjaman",
                                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                                                    ),
                                                    Text(
                                                      history['tanggal_peminjaman'] ?? '-',
                                                      style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const Divider(color: Color(0xFF001A72)),
                                            const Padding(
                                              padding: EdgeInsets.only(top: 8),
                                              child: Center(
                                                child: Text(
                                                  "Perpindahan",
                                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                                                ),
                                              ),
                                            ),
                                            _centeredRoomInfo(history['ruang_asal'], history['ruang_tujuan']),
                                            const SizedBox(height: 8),
                                            _infoRow(Icons.event, "Nama Event", history['nama_event']),
                                            _infoRow(Icons.list_alt, "Nama Pengembalian", history['pengembalian_oleh']),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: Color(0xFF001A72)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value ?? '-', textAlign: TextAlign.right)),
        ],
      ),
    );
  }

  Widget _centeredRoomInfo(String? ruangAsal, String? ruangTujuan) {
    return Padding(
      padding: const EdgeInsets.only(top: 8), // Tambahkan margin atas
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              ruangAsal ?? '-',
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.arrow_forward, color: Color(0xFF001A72)),
          ),
          Expanded(
            child: Text(
              ruangTujuan ?? '-',
              textAlign: TextAlign.start,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
