import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';

class FormInputBarang extends StatefulWidget {
  const FormInputBarang({super.key});

  @override
  State<FormInputBarang> createState() => _FormInputBarangState();
}

class _FormInputBarangState extends State<FormInputBarang> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();
  final TextEditingController _jumlahController = TextEditingController();
  String? _selectedKode;
  int? _selectedLantai;
  String? _selectedRuangan;

  // Mapping kode barang dengan keterangannya
  final Map<String, String> _kodeBarangDetail = {
    'KH': 'Kabel HDMI',
    'KO': 'Kabel Olor',
    'Pro': 'Proyektor',
    'DIGSI': 'Digital Sign',
    'MTV': 'Mobile TV',
    'TVD': 'TV Proyektor',
    'VIDPOS': 'Video Proyektor', 
    'VIDHELL' : 'Videotron Hall',
    'SCPR': 'Screen Proyektor'
  };

  final List<String> _kodeBarangList = [
    'KH',
    'KO',
    'Pro',
    'DIGSI',
    'MTV',
    'TVD',
    'VIDPOS',
    'VIDHELL',
    'SCPR',
  ];

  Map<int, List<String>> _ruanganPerLantai = {};
  List<String> _ruanganList = [];

  // Custom InputDecoration method to match the provided style
  InputDecoration textFieldDecoration(String hint, {bool isReadOnly = false, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: isReadOnly ? Colors.grey.shade200 : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      suffixIcon: suffixIcon,
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchRuangan();
  }

  Future<void> _fetchRuangan() async {
    try {
      QuerySnapshot snapshot =
          await FirebaseFirestore.instance.collection('ruangan').get();

      if (snapshot.docs.isEmpty) {
        print("Firestore kosong atau koleksi 'ruangan' tidak ditemukan!");
      }

      Map<int, List<String>> tempMap = {};

      for (var doc in snapshot.docs) {
        print("Dokumen ditemukan: ${doc.data()}"); // Debugging
        int lantai = int.tryParse(doc['lantai'].toString()) ?? 0;
        String namaRuangan = doc['nama'];

        if (!tempMap.containsKey(lantai)) {
          tempMap[lantai] = [];
        }
        tempMap[lantai]!.add(namaRuangan);
      }

      setState(() {
        _ruanganPerLantai = tempMap;
      });

      print("Data ruangan berhasil diambil: $_ruanganPerLantai"); // Debugging
    } catch (e) {
      print('Error fetching ruangan: $e');
    }
  }

  Future<void> _simpanData() async {
    if (_formKey.currentState!.validate()) {
      try {
        int jumlah = int.tryParse(_jumlahController.text) ?? 1;
        await FirestoreService.simpanBarang(
          _selectedKode!,
          _namaController.text,
          _deskripsiController.text,
          _selectedRuangan!,
          jumlah,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Data berhasil disimpan'),
              backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Gagal menyimpan data: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<int> sortedLantai = _ruanganPerLantai.keys.toList()..sort();

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nama Barang',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 10),
              TextFormField(
                controller: _namaController,
                decoration: textFieldDecoration('Masukkan nama barang'),
                validator: (value) => value == null || value.isEmpty
                    ? 'Nama barang tidak boleh kosong'
                    : null,
              ),
              const SizedBox(height: 20),
              const Text('Kode Barang',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _selectedKode,
                decoration: textFieldDecoration('Pilih kode'),
                hint: const Text('Pilih kode'),
                dropdownColor: Colors.white,
                items: _kodeBarangList
                    .map((kode) => DropdownMenuItem(
                          value: kode,
                          child: Text('$kode - ${_kodeBarangDetail[kode]}'),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _selectedKode = value),
                validator: (value) => value == null || value.isEmpty
                    ? 'Pilih salah satu kode barang'
                    : null,
              ),
              const SizedBox(height: 20),
              const Text('Deskripsi',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 10),
              TextFormField(
                controller: _deskripsiController,
                maxLines: 3,
                decoration: textFieldDecoration('Masukkan deskripsi barang'),
                validator: (value) => value == null || value.isEmpty
                    ? 'Deskripsi tidak boleh kosong'
                    : null,
              ),
              const SizedBox(height: 20),
              const Text('Jumlah Barang',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 10),
              TextFormField(
                controller: _jumlahController,
                decoration: textFieldDecoration('Masukkan jumlah barang'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Jumlah barang tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const Text('Lantai',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                value: _selectedLantai,
                decoration: textFieldDecoration('Pilih lantai'),
                hint: const Text('Pilih lantai'),
                dropdownColor: Colors.white,
                items: sortedLantai.map((lantai) => DropdownMenuItem(
                  value: lantai,
                  child: Text("Lantai $lantai"),
                )).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedLantai = value;
                    _ruanganList = _ruanganPerLantai[_selectedLantai] ?? [];
                    _selectedRuangan = null;
                  });
                },
              ),
              const SizedBox(height: 20),
              const Text('Ruangan Asal',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _selectedRuangan,
                decoration: textFieldDecoration('Pilih ruangan'),
                hint: const Text('Pilih ruangan'),
                dropdownColor: Colors.white,
                items: _ruanganList
                    .map((ruangan) =>
                        DropdownMenuItem(value: ruangan, child: Text(ruangan)))
                    .toList(),
                onChanged: (value) => setState(() => _selectedRuangan = value),
                validator: (value) => value == null || value.isEmpty
                    ? 'Pilih salah satu ruangan'
                    : null,
              ),
              const SizedBox(height: 40),
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF001A72),
                    minimumSize: Size(double.infinity, 50), // Make button full width
                  ),
                  onPressed: _simpanData,
                  child: const Text('Konfirmasi',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, 
                          color: Colors.white,
                          fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}