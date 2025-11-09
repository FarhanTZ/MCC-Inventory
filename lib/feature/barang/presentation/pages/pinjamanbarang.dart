import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../services/FirestoreHelper.dart';
import '../widget/FormFields.dart';
import '../services/PinjamanBarangService.dart';
import '../widget/PinjamanSelesaiPage.dart';

class PinjamanbarangPage extends StatefulWidget {
  final List<Map<String, dynamic>> selectedBarangData;

  const PinjamanbarangPage({super.key, required this.selectedBarangData});

  @override
  _PinjamanbarangPageState createState() => _PinjamanbarangPageState();
}

class _PinjamanbarangPageState extends State<PinjamanbarangPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController namaEventController = TextEditingController();
  final TextEditingController keteranganController = TextEditingController();
  String? _selectedLantai;
  final Map<String, int> _jumlahPinjam = {};
  String? _selectedRuanganTujuan;
  Map<String, List<String>> _ruanganPerLantai = {};
  List<String> _ruanganList = [];

  @override
  void initState() {
    super.initState();
    _fetchRuangan();
    for (var item in widget.selectedBarangData) {
      _jumlahPinjam[item['kode_barang']] = 1; // Default pinjam 1
    }
  }

  Future<void> _fetchRuangan() async {
    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance.collection('ruangan').get();

      Map<String, List<String>> tempMap = {};
      for (var doc in snapshot.docs) {
        String lantai = doc['lantai'].toString();
        String namaRuangan = doc['nama'];

        tempMap.putIfAbsent(lantai, () => []).add(namaRuangan);
      }

      setState(() {
        _ruanganPerLantai = Map.fromEntries(
          tempMap.entries.toList()
            ..sort((a, b) => int.parse(a.key).compareTo(int.parse(b.key))),
        );
      });
    } catch (e) {
      print('Error fetching ruangan: $e');
    }
  }

  Future<void> showLoadingDialog(BuildContext context, String message) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                const CircularProgressIndicator(color: Color(0xFF001A72)),
                const SizedBox(width: 20),
                Expanded(child: Text(message, style: const TextStyle(fontSize: 16))),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _checkBarangAvailability() async {
    for (var item in widget.selectedBarangData) {
      String kodeBarang = item['kode_barang'] ?? '';
      if (kodeBarang.isEmpty) continue;

      try {
        String prefix = kodeBarang.replaceAll(RegExp(r'[^A-Za-z]'), '');
        String categoryId = await PinjamanBarangService.getCategoryId(prefix);
        var barangDetails = await PinjamanBarangService.getBarangDetails(categoryId, kodeBarang);

        int stokTersedia = barangDetails?['stock'] ?? 0;
        int jumlahDipinjam = _jumlahPinjam[kodeBarang] ?? 1;

        if (stokTersedia < jumlahDipinjam) {
          // Jika ada barang yang tidak tersedia, tampilkan dialog dan hentikan proses
          if (mounted) {
            await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text("Barang Tidak Tersedia"),
                content: Text(
                    "Maaf, stok barang '${item['nama_barang']}' tidak mencukupi. Sisa stok: $stokTersedia."),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("OK"),
                  ),
                ],
              ),
            );
          }
          return false; // Mengindikasikan ada barang yang tidak tersedia
        }
      } catch (e) {
        // Tangani error jika kategori atau barang tidak ditemukan
        print("Error checking availability: $e");
        // Bisa juga menampilkan dialog error di sini
        return false;
      }
    }
    return true; // Semua barang tersedia
  }

  void saveDataToFirestore() async {
    if (_formKey.currentState!.validate()) {
      if (!await _checkBarangAvailability()) return; // Hentikan jika ada barang yang tidak tersedia

      bool? isConfirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.help_outline, color: Color(0xFF001A72), size: 60),
                  const SizedBox(height: 16),
                  const Text("Konfirmasi Peminjaman", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  const Text("Apakah Anda yakin ingin meminjam barang ini?", textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.grey.shade200,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text("Batal", style: TextStyle(color: Colors.black)),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF001A72),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text("Ya", style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (isConfirmed == true) {
        await showLoadingDialog(context, "Menyimpan data peminjaman...");

        for (var item in widget.selectedBarangData) {
          await FirestoreHelper.savePinjamanData(
            context: context,
            namaEvent: namaEventController.text,
            ruangTujuan: _selectedRuanganTujuan ?? '',
            ruangAsal: item['ruangan_asal'] ?? 'Tidak diketahui',
            tanggalPeminjaman: DateFormat('d/M/yyyy').format(DateTime.now()),
            barangData: [item],
            jumlahPinjam: _jumlahPinjam[item['kode_barang']] ?? 1,
            keterangan: keteranganController.text,
          );
        }

        if (context.mounted) Navigator.of(context).pop();

        if (context.mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PinjamanSelesaiPage(),
            ),
          );

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const PinjamanSelesaiPage()),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<String> sortedLantai = _ruanganPerLantai.keys.toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text("Form Peminjaman Barang", style: TextStyle(color: Color(0xFF001A72), fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Color(0xFF001A72)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 30),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Barang yang Dipilih:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                const SizedBox(height: 8),
                ...widget.selectedBarangData.map((item) => Card(
                      color: Colors.white,
                      elevation: 4,
                      shadowColor: Colors.grey.withOpacity(0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFF001A72), width: 1),
                      ),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['nama_barang'] ?? "Tidak diketahui",
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text("Kode Barang: ${item['kode_barang'] ?? '-'}",
                                style: const TextStyle(fontSize: 14, color: Colors.black87)),
                            Text("Ruangan Asal: ${item['ruangan_asal'] ?? 'Tidak diketahui'}",
                                style: const TextStyle(fontSize: 14, color: Colors.black87)),
                            // Text("Kondisi: ${item['kondisi'] ?? '-'}",
                            //     style: const TextStyle(fontSize: 14, color: Colors.black87)),
                            const SizedBox(height: 8),
                            const Divider(thickness: 1, color: Colors.grey),
                            const Text("Deskripsi Barang:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 4),
                            Text(item['deskripsi'] ?? 'Tidak ada deskripsi.',
                                style: const TextStyle(fontSize: 13, color: Colors.black87)),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("Stok Tersedia: ${item['stock'] ?? 1}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                                SizedBox(
                                  width: 150,
                                  child: TextFormField(
                                    initialValue: _jumlahPinjam[item['kode_barang']].toString(),
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: 'Jumlah Pinjam',
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    onChanged: (value) {
                                      int? jumlah = int.tryParse(value);
                                      if (jumlah != null) {
                                        setState(() {
                                          _jumlahPinjam[item['kode_barang']] = jumlah;
                                        });
                                      }
                                    },
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Jumlah harus diisi';
                                      }
                                      int? jumlah = int.tryParse(value);
                                      int stok = item['stock'] ?? 1;
                                      if (jumlah == null || jumlah <= 0) {
                                        return 'Jumlah tidak valid';
                                      }
                                      if (jumlah > stok) {
                                        return 'Maks. $stok';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 20),
                labelText("Nama Event"),
                inputField(namaEventController, "Nama Event"),
                const SizedBox(height: 16),
                labelText("Lantai Tujuan"),
                DropdownButtonFormField<String>(
                  value: _selectedLantai,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  hint: const Text('Pilih lantai'),
                  dropdownColor: Colors.white,
                  items: sortedLantai
                      .map((lantai) => DropdownMenuItem(
                            value: lantai,
                            child: Text("Lantai $lantai"),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedLantai = value;
                      _ruanganList = _ruanganPerLantai[value] ?? [];
                      _selectedRuanganTujuan = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                labelText("Ruang Tujuan"),
                DropdownButtonFormField<String>(
                  value: _selectedRuanganTujuan,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  hint: const Text('Pilih ruangan'),
                  dropdownColor: Colors.white,
                  items: _ruanganList
                      .map((ruangan) => DropdownMenuItem(
                            value: ruangan,
                            child: Text(ruangan),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() => _selectedRuanganTujuan = value),
                ),
                const SizedBox(height: 16),
                labelText("Keterangan"),
                inputField(keteranganController, "Keterangan"),
                const SizedBox(height: 30),
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001A72),
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 4,
                    ),
                    onPressed: saveDataToFirestore,
                    child: const Text("Konfirmasi", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
