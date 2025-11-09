import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  _HistoryPageState createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  DateTime? selectedDate;
  List<DocumentSnapshot> historyDocs = [];
  DocumentSnapshot? lastDocument;
  bool isLoading = false;
  bool hasMore = true;
  int limit = 12;

  final ScrollController _scrollController = ScrollController();
  bool _showScrollToTopButton = false;

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Semua';

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp is Timestamp) {
      return DateFormat('dd MMM yyyy, HH:mm').format(timestamp.toDate());
    }
    return timestamp?.toString() ?? '-';
  }

  Map<String, List<DocumentSnapshot>> _groupByDate(
      List<DocumentSnapshot> docs) {
    Map<String, List<DocumentSnapshot>> groupedData = {};

    for (var doc in docs) {
      var data = doc.data() as Map<String, dynamic>;
      Timestamp? timestamp = data['tanggal_pengembalian'] as Timestamp?;
      String tanggal = timestamp != null
          ? DateFormat('dd/MM/yyyy').format(timestamp.toDate())
          : 'Tanpa Tanggal';

      groupedData.putIfAbsent(tanggal, () => []);
      groupedData[tanggal]!.add(doc);
    }

    return groupedData;
  }

  Future<void> _pickDate(BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF001A72),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
        historyDocs.clear();
        lastDocument = null;
        hasMore = true;
      });

      fetchHistory();
    }
  }

  void _clearFilters() {
    setState(() {
      selectedDate = null;
      _searchQuery = '';
      _searchController.clear();
      _selectedFilter = 'Semua';
      historyDocs.clear();
      lastDocument = null;
      hasMore = true;
    });
    fetchHistory();
  }

  Future<void> exportToPDF() async {
    try {
      // Buat dokumen PDF
      final pdf = pw.Document();

      // Tambahkan halaman ke dokumen
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) {
            return pw.Container(
              alignment: pw.Alignment.center,
              margin: const pw.EdgeInsets.only(bottom: 20),
              child: pw.Text(
                'Laporan Riwayat Peminjaman',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            );
          },
          footer: (context) {
            return pw.Container(
              alignment: pw.Alignment.centerRight,
              margin: const pw.EdgeInsets.only(top: 20),
              child: pw.Text(
                'Halaman ${context.pageNumber} dari ${context.pagesCount}',
                style: const pw.TextStyle(
                  fontSize: 10,
                ),
              ),
            );
          },
          build: (pw.Context context) {
            // Mengelompokkan data berdasarkan tanggal
            Map<String, List<DocumentSnapshot>> groupedData =
                _groupByDate(historyDocs);

            List<pw.Widget> widgets = [];

            // Informasi filter
            if (selectedDate != null ||
                _searchQuery.isNotEmpty ||
                _selectedFilter != 'Semua') {
              widgets.add(
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  margin: const pw.EdgeInsets.only(bottom: 20),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(10)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Filter yang diterapkan:',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      if (selectedDate != null)
                        pw.Text(
                            'Tanggal: ${DateFormat('dd/MM/yyyy').format(selectedDate!)}'),
                      if (_searchQuery.isNotEmpty)
                        pw.Text('Pencarian: "$_searchQuery"'),
                      if (_selectedFilter != 'Semua')
                        pw.Text('Status: $_selectedFilter'),
                    ],
                  ),
                ),
              );
            }

            // Tambahkan informasi jika tidak ada data
            if (historyDocs.isEmpty) {
              widgets.add(
                pw.Container(
                  padding: const pw.EdgeInsets.all(40),
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'Tidak ada data yang ditemukan',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              );
            }

            // Loop melalui grup berdasarkan tanggal
            int rowNumber = 1; // Inisialisasi nomor baris

            groupedData.forEach((date, docs) {
              // Menambahkan header tanggal
              widgets.add(
                pw.Container(
                  padding:
                      const pw.EdgeInsets.only(top: 20, bottom: 10, left: -10),
                  child: pw.Text(
                    'Tanggal: $date',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              );

              final paddedTable = pw.Padding(
                padding: const pw.EdgeInsets.only(left: -10),
                child: pw.Table(
                  border: const pw.TableBorder(
                    horizontalInside:
                        pw.BorderSide(width: 0.5, color: PdfColors.grey300),
                    verticalInside:
                        pw.BorderSide(width: 0.5, color: PdfColors.grey300),
                    top: pw.BorderSide(width: 1, color: PdfColors.grey400),
                    bottom: pw.BorderSide(width: 1, color: PdfColors.grey400),
                    left: pw.BorderSide(width: 1, color: PdfColors.grey400),
                    right: pw.BorderSide(width: 1, color: PdfColors.grey400),
                  ),
                  children: [
                    pw.TableRow(
                      decoration:
                          const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        _pdfTableCell('No', isHeader: true),
                        _pdfTableCell('Peminjam', isHeader: true),
                        _pdfTableCell('Event', isHeader: true),
                        _pdfTableCell('Barang', isHeader: true),
                        _pdfTableCell('Kode', isHeader: true),
                        _pdfTableCell('Ruang', isHeader: true),
                        _pdfTableCell('Pengembali', isHeader: true),
                      ],
                    ),
                    ...docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final isReturned = data['pengembalian_oleh'] != null;
                      final currentRowNumber = rowNumber++;

                      return pw.TableRow(
                        children: [
                          _pdfTableCell(currentRowNumber.toString(),
                              isHeader: false, alignment: pw.Alignment.center),
                          _pdfTableCell(data['nama_user'] ?? '-'),
                          _pdfTableCell(data['nama_event'] ?? '-'),
                          _pdfTableCell(data['nama_barang'] ?? '-'),
                          _pdfTableCell(data['kode_barang'] ?? '-'),
                          _pdfTableCell('${data['ruang_tujuan'] ?? '-'}'),
                          _pdfTableCell('${data['pengembalian_oleh'] ?? '-'}'),
                        ],
                      );
                    }),
                  ],
                ),
              );

              widgets.add(paddedTable);
              widgets.add(pw.SizedBox(height: 10));
            });

            // Tambahkan ringkasan jumlah data
            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.only(top: 20),
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  'Total data: ${historyDocs.length}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            );

            return widgets;
          },
        ),
      );

      // Menampilkan dialog pratinjau PDF
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name:
            'Laporan_Riwayat_Peminjaman_${DateFormat('dd-MM-yyyy').format(DateTime.now())}',
      );

      // Menampilkan pesan sukses
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF berhasil dibuat'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      // Menampilkan pesan error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat PDF: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  pw.Widget _pdfTableCell(String text,
      {bool isHeader = false, PdfColor? textColor, pw.Alignment? alignment}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      alignment: alignment ??
          (isHeader ? pw.Alignment.center : pw.Alignment.centerLeft),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9,
          fontWeight: isHeader ? pw.FontWeight.bold : null,
          color: textColor,
        ),
      ),
    );
  }

  String formatTanggal(Timestamp? timestamp) {
    if (timestamp == null) return '-';

    DateTime date = timestamp.toDate();
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Future<void> fetchHistory({bool loadMore = false}) async {
    if (isLoading || !loadMore && hasMore == false) return;

    setState(() {
      isLoading = true;
    });

    try {
      // Base query
      Query query = FirebaseFirestore.instance
          .collection('history_peminjaman')
          .orderBy('tanggal_pengembalian', descending: true);

      // Apply date filter if selected
      if (selectedDate != null) {
        Timestamp startOfDay = Timestamp.fromDate(
          DateTime(selectedDate!.year, selectedDate!.month, selectedDate!.day,
              0, 0, 0),
        );

        Timestamp endOfDay = Timestamp.fromDate(
          DateTime(selectedDate!.year, selectedDate!.month, selectedDate!.day,
              23, 59, 59),
        );

        query = query
            .where('tanggal_pengembalian', isGreaterThanOrEqualTo: startOfDay)
            .where('tanggal_pengembalian', isLessThan: endOfDay);
      }

      // Apply status filter if needed
      if (_selectedFilter == 'Dipinjam') {
        query = query.where('pengembalian_oleh', isNull: true);
      } else if (_selectedFilter == 'Dikembalikan') {
        query = query.where('pengembalian_oleh', isNotEqualTo: null);
      }

      // Apply pagination
      if (loadMore && lastDocument != null) {
        query = query.startAfterDocument(lastDocument!);
      }

      // Apply limit to the query
      query = query.limit(limit);

      // Execute the query
      QuerySnapshot snapshot = await query.get();

      // Process the results
      if (!loadMore) {
        historyDocs.clear(); // Clear only if not loading more
      }

      // Filter results by search query if needed
      List<DocumentSnapshot> filteredDocs = snapshot.docs;
      if (_searchQuery.isNotEmpty) {
        filteredDocs = snapshot.docs.where((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          String lowerQuery = _searchQuery.toLowerCase();

          return (data['nama_user']?.toString().toLowerCase() ?? '')
                  .contains(lowerQuery) ||
              (data['nama_event']?.toString().toLowerCase() ?? '')
                  .contains(lowerQuery) ||
              (data['nama_barang']?.toString().toLowerCase() ?? '')
                  .contains(lowerQuery) ||
              (data['kode_barang']?.toString().toLowerCase() ?? '')
                  .contains(lowerQuery) ||
              (data['ruang_asal']?.toString().toLowerCase() ?? '')
                  .contains(lowerQuery) ||
              (data['ruang_tujuan']?.toString().toLowerCase() ?? '')
                  .contains(lowerQuery);
        }).toList();
      }

      // Update state with new data
      setState(() {
        if (filteredDocs.isNotEmpty) {
          if (snapshot.docs.isNotEmpty) {
            lastDocument = snapshot.docs.last;
          }
          historyDocs.addAll(filteredDocs);
        }
        isLoading = false;
        hasMore = snapshot.docs.length == limit;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // Setup debouncer for search to avoid too many queries
  Timer? _debounce;

  _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      setState(() {
        _searchQuery = query;
        historyDocs.clear();
        lastDocument = null;
        hasMore = true;
      });
      fetchHistory();
    });
  }

  @override
  void initState() {
    super.initState();
    fetchHistory();

    // Set up search listener with debounce
    _searchController.addListener(() {
      _onSearchChanged(_searchController.text);
    });

    _scrollController.addListener(() {
      if (_scrollController.offset > 200) {
        setState(() => _showScrollToTopButton = true);
      } else {
        setState(() => _showScrollToTopButton = false);
      }

      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !isLoading &&
          hasMore) {
        fetchHistory(loadMore: true);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Group the historyDocs by date
    Map<String, List<DocumentSnapshot>> groupedHistoryDocs =
        _groupByDate(historyDocs);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Match ActivityPage background
      appBar: AppBar(
        title: const Text(
          "Riwayat Peminjaman",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
          ),
        ),
        backgroundColor:
            const Color(0xFF001A72), // Match ActivityPage primary color
        elevation: 0,
        actions: [
          IconButton(
            onPressed: exportToPDF,
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            tooltip: "Export PDF",
          ),
          IconButton(
            onPressed: _clearFilters,
            icon: Icon(
              Icons.refresh,
              color: selectedDate != null ||
                      _searchQuery.isNotEmpty ||
                      _selectedFilter != 'Semua'
                  ? Colors.white
                  : Colors.white60,
            ),
            tooltip: "Reset Filter",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Expanded Blue Header Background with Rounded Bottom
          Material(
            color: const Color(0xFF001A72),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(20), // Bentuk melengkung bawah
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                children: [
                  // Search Bar
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: "Search",
                      prefixIcon:
                          const Icon(Icons.search, color: Color(0xFF001A72)),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Filter Buttons
                  Row(
                    children: [
                      // Date Filter Button
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 10, horizontal: 0),
                            decoration: BoxDecoration(
                              color: Colors.white, // Tetap putih
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFF001A72)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                )
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: selectedDate != null
                                      ? const Color(
                                          0xFF001A72) // Sudah pilih: biru
                                      : const Color(
                                          0xFF001A72)  // Belum pilih: abu-abu
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  selectedDate != null
                                      ? DateFormat('dd/MM/yyyy')
                                          .format(selectedDate!)
                                      : "Pilih Tanggal",
                                  style: TextStyle(
                                    color: selectedDate != null
                                        ? const Color(
                                            0xFF001A72) // Sudah pilih: biru
                                        : const Color(
                                            0xFF001A72), // Belum pilih: abu-abu
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Active filters display
          if (selectedDate != null ||
              _searchQuery.isNotEmpty ||
              _selectedFilter != 'Semua')
            Container(
              color: const Color(
                  0xFFE6F0FF), // Match ActivityPage light blue color
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Text(
                    "Filter aktif:",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                  ),
                  const SizedBox(width: 8),
                  if (selectedDate != null)
                    _filterChip(
                      DateFormat('dd/MM/yyyy').format(selectedDate!),
                      Icons.calendar_today,
                      () {
                        setState(() {
                          selectedDate = null;
                          historyDocs.clear();
                          lastDocument = null;
                          hasMore = true;
                        });
                        fetchHistory();
                      },
                    ),
                  if (_searchQuery.isNotEmpty)
                    _filterChip(
                      "\"$_searchQuery\"",
                      Icons.search,
                      () {
                        setState(() {
                          _searchQuery = '';
                          _searchController.clear();
                          historyDocs.clear();
                          lastDocument = null;
                          hasMore = true;
                        });
                        fetchHistory();
                      },
                    ),
                ],
              ),
            ),

          // Content area
          Expanded(
            child: isLoading && historyDocs.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: Color(0xFF001A72)),
                        SizedBox(height: 16),
                        Text("Memuat data..."),
                      ],
                    ),
                  )
                : historyDocs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.search_off,
                                size: 64, color: Color(0xFF6B7280)),
                            const SizedBox(height: 16),
                            const Text(
                              "Tidak ada data yang ditemukan",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              selectedDate != null ||
                                      _searchQuery.isNotEmpty ||
                                      _selectedFilter != 'Semua'
                                  ? "Coba ubah filter pencarian Anda"
                                  : "Belum ada riwayat peminjaman",
                              style: const TextStyle(color: Color(0xFF6B7280)),
                            ),
                            const SizedBox(height: 24),
                            if (selectedDate != null ||
                                _searchQuery.isNotEmpty ||
                                _selectedFilter != 'Semua')
                              ElevatedButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(Icons.refresh),
                                label: const Text("Reset Filter"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF001A72),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 2,
                                ),
                              ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount:
                            groupedHistoryDocs.keys.length + (hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == groupedHistoryDocs.keys.length) {
                            // Show loading more indicator/button
                            return Container(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              alignment: Alignment.center,
                              child: isLoading
                                  ? const CircularProgressIndicator(
                                      color: Color(0xFF001A72))
                                  : ElevatedButton(
                                      onPressed: () {
                                        fetchHistory(loadMore: true);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF001A72),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 12),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        elevation: 2,
                                      ),
                                      child: const Text("Muat Lebih Banyak"),
                                    ),
                            );
                          }

                          String dateKey =
                              groupedHistoryDocs.keys.elementAt(index);
                          List<DocumentSnapshot> docsForDate =
                              groupedHistoryDocs[dateKey]!;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Display the date header
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                child: Text(
                                  dateKey,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(
                                          0xFF001A72),
                                  ),
                                ),
                              ),
                              // Display cards for each document
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: docsForDate.length,
                                itemBuilder: (context, cardIndex) {
                                  var history = docsForDate[cardIndex].data()
                                      as Map<String, dynamic>;
                                  bool isReturned =
                                      history['pengembalian_oleh'] != null;

                                  return _buildBorrowingCard(
                                      history, isReturned);
                                },
                              ),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: _showScrollToTopButton
          ? FloatingActionButton(
              onPressed: _scrollToTop,
              backgroundColor: const Color(0xFF001A72),
              mini: true,
              child: const Icon(Icons.arrow_upward, size: 20),
            )
          : null,
    );
  }

  // New card design similar to ActivityPage
  Widget _buildBorrowingCard(Map<String, dynamic> history, bool isReturned) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ExpansionTile(
          collapsedBackgroundColor: Colors.white,
          backgroundColor: Colors.white,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: _buildCardHeader(history, isReturned),
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF8F9FA),
                border: Border(
                  top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: _buildCardDetails(history, isReturned),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardHeader(Map<String, dynamic> history, bool isReturned) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Status icon
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color:
                isReturned ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Icon(
            isReturned ? Icons.check_circle : Icons.hourglass_bottom,
            color:
                isReturned ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        // Title and time
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${history['nama_barang'] ?? 'Barang'} - ${history['kode_barang'] ?? '-'}",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 12,
                    color: Color(0xFF6B7280),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatTimestamp(history['tanggal_pengembalian']),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Status badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color:
                isReturned ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            isReturned ? "Dikembalikan" : "Dipinjam",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isReturned
                  ? const Color(0xFF059669)
                  : const Color(0xFFD97706),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCardDetails(Map<String, dynamic> history, bool isReturned) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailRow("Peminjam", history['nama_user'] ?? '-'),
        _buildDetailRow("Event", history['nama_event'] ?? '-'),
        _buildDetailRow(
            "Tgl. Peminjaman", _formatTimestamp(history['tanggal_peminjaman'])),
        _buildDetailRow("Ruang", "${history['ruang_tujuan'] ?? '-'}"),
        if (isReturned) ...[
          const Divider(height: 24, thickness: 1, color: Color(0xFFE5E7EB)),
          _buildDetailRow(
              "Dikembalikan oleh", history['pengembalian_oleh'] ?? '-'),
          _buildDetailRow("Tgl. Kembali",
              _formatTimestamp(history['tanggal_pengembalian'])),
          if (history['catatan_pengembalian'] != null &&
              history['catatan_pengembalian'].toString().isNotEmpty)
            _buildDetailRow("Catatan", history['catatan_pengembalian']),
        ],
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
          const Text(": ", style: TextStyle(color: Color(0xFF6B7280))),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: const Color(0xFF001A72)),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF001A72),
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.close, size: 14, color: Color(0xFF6B7280)),
            ],
          ),
        ),
      ),
    );
  }
}
