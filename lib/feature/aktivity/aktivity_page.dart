import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart'; // Import Lottie package

class AktivityPage extends StatefulWidget {
  const AktivityPage({super.key});

  @override
  _AktivityPageState createState() => _AktivityPageState();
}

class _AktivityPageState extends State<AktivityPage> {
  String? currentUserId;
  String? currentUsername;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUser();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          "Aktivitas Peminjaman",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
          ),
        ),
        backgroundColor: const Color(0xFF001A72),
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() {
                isLoading = true;
              });
              Future.delayed(const Duration(milliseconds: 500), () {
                setState(() {
                  isLoading = false;
                });
              });
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              // child: CircularProgressIndicator(
              //   color: Color(0xFF001A72),
              // ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collectionGroup('pinjaman')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF001A72),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Replace Image.asset with Lottie.asset
                        Lottie.asset(
                          'assets/animation/Pinjaman.json', // Update with your Lottie animation file
                          height: 400, // Adjust size as needed
                          width: 400,
                          fit: BoxFit.contain,
                          repeat: true, // Set to true for looping animation
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "Belum ada Barang peminjaman",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                List<DocumentSnapshot> allDocs = snapshot.data!.docs;

                // Group by user ID, date, AND nama_event
                Map<String, List<DocumentSnapshot>> groups = {};
                for (var doc in allDocs) {
                  Map<String, dynamic> d = doc.data() as Map<String, dynamic>;
                  String groupKey =
                      "${d['uid_user']}_${d['tanggal_peminjaman']}_${d['nama_event']}";
                  if (!groups.containsKey(groupKey)) {
                    groups[groupKey] = [];
                  }
                  groups[groupKey]!.add(doc);
                }

                List<MapEntry<String, List<DocumentSnapshot>>> groupList =
                    groups.entries.toList();

                return ListView.builder(
                  itemCount: groupList.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    List<DocumentSnapshot> groupDocs = groupList[index].value;
                    Map<String, dynamic> groupData =
                        groupDocs.first.data() as Map<String, dynamic>;

                    return _buildBorrowingCard(groupDocs, groupData);
                  },
                );
              },
            ),
    );
  }

  Widget _buildBorrowingCard(
      List<DocumentSnapshot> groupDocs, Map<String, dynamic> groupData) {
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
          title: _buildCardHeader(groupDocs, groupData),
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF8F9FA),
                border: Border(
                  top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: _buildCardDetails(groupDocs, groupData),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildCardHeader(
      List<DocumentSnapshot> groupDocs, Map<String, dynamic> groupData) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE6F0FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.assignment,
            color: Color(0xFF001A72),
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                groupData['nama_user'] ?? "Tidak diketahui",
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                groupData['nama_event'] ?? "Tidak diketahui",
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ),
        FutureBuilder<String>(
          future: _getStatusFromAnyBarang(groupDocs.first),
          builder: (context, statusSnapshot) {
            if (!statusSnapshot.hasData) {
              return const SizedBox();
            }
            return _buildStatusBadge(statusSnapshot.data ?? "Unknown");
          },
        ),
      ],
    );
  }

  Widget _buildCardDetails(
      List<DocumentSnapshot> groupDocs, Map<String, dynamic> groupData) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailRow(
          Icons.calendar_today,
          "Tanggal Pinjam",
          _formatDate(groupData['tanggal_peminjaman']),
        ),
        const SizedBox(height: 8),
        _buildDetailRow(
          Icons.location_on,
          "Ruang Tujuan",
          groupData['ruang_tujuan'] ?? '-',
        ),
        const SizedBox(height: 16),

        const Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
        const SizedBox(height: 16),

        // Borrowed items section
        Row(
          children: [
            const Icon(
              Icons.inventory_2,
              size: 18,
              color: Color(0xFF001A72),
            ),
            const SizedBox(width: 8),
            const Text(
              "Daftar Barang",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F0FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "${groupDocs.length}",
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF001A72),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // List of borrowed items
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: groupDocs.length,
            separatorBuilder: (context, index) => const Divider(
              height: 1,
              thickness: 1,
              indent: 16,
              endIndent: 16,
              color: Color(0xFFE5E7EB),
            ),
            itemBuilder: (context, index) {
              var data = groupDocs[index].data() as Map<String, dynamic>;
              return ListTile(
                dense: true,
                visualDensity: const VisualDensity(vertical: -2),
                title: Text(
                  data['nama_barang'] ?? "Tidak diketahui",
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1F2937),
                  ),
                ),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    data['kode_barang'] ?? "Tidak diketahui",
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        if (groupData['keterangan'] != null &&
            groupData['keterangan'].toString().isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Keterangan:",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  groupData['keterangan'] ?? '-',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),

        const SizedBox(height: 8),

        // Action button
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF001A72),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: const Text(
              "Konfirmasi Pengembalian",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              _konfirmasiPengembalianGroup(groupDocs, groupData);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: const Color(0xFF6B7280),
        ),
        const SizedBox(width: 8),
        Text(
          "$label:",
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(width: 8),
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
    );
  }

  Widget _buildStatusBadge(String status) {
    // Set default values to "Dipinjam" (borrowed) status
    Color bgColor = const Color(0xFFFEF3C7);
    Color textColor = const Color(0xFFD97706);
    IconData statusIcon = Icons.pending_actions;
    String statusText = "Dipinjam";

    // We're not using the status parameter to determine the display
    // as we only want to show "Dipinjam" status
    // The switch statement has been removed

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            statusIcon,
            size: 14,
            color: textColor,
          ),
          const SizedBox(width: 4),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return '-';

    try {
      if (timestamp is Timestamp) {
        DateTime dateTime = timestamp.toDate();
        return DateFormat('dd MMM yyyy', 'id_ID').format(dateTime);
      } else if (timestamp is String) {
        // Try to parse the string if it's in a recognized format
        return timestamp;
      }
    } catch (e) {
      print("Error formatting date: $e");
    }

    return '-';
  }

  Future<String> _getStatusFromAnyBarang(DocumentSnapshot doc) async {
    try {
      var parentRef = doc.reference.parent.parent;
      if (parentRef != null) {
        var barangDoc = await parentRef.get();
        if (barangDoc.exists) {
          return (barangDoc.data() as Map<String, dynamic>)['status'] ??
              "Unknown";
        }
      }
      return "Unknown";
    } catch (e) {
      print("Error getting status: $e");
      return "Unknown";
    }
  }

  Future<void> _saveUsernameToPrefs(String username) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', username);
  }

  Future<String?> _getUsernameFromPrefs() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('username');
  }

  Future<void> _fetchCurrentUser() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        setState(() {
          currentUserId = user.uid;
        });

        String? cachedUsername = await _getUsernameFromPrefs();
        if (cachedUsername != null) {
          setState(() {
            currentUsername = cachedUsername;
            isLoading = false;
          });
        } else {
          DocumentSnapshot userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

          if (userDoc.exists) {
            String fetchedUsername = userDoc['username'] ?? 'Tidak Diketahui';
            setState(() {
              currentUsername = fetchedUsername;
              isLoading = false;
            });
            _saveUsernameToPrefs(fetchedUsername);
          } else {
            setState(() {
              isLoading = false;
            });
          }
        }
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching user: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _konfirmasiPengembalianGroup(
    List<DocumentSnapshot> groupDocs, Map<String, dynamic> groupData) async {
    bool? konfirmasi = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F0FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.assignment_return,
                  color: Color(0xFF001A72),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "Konfirmasi Pengembalian",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Apakah Anda yakin ingin mengembalikan semua barang ini?",
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF4B5563),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  children: [
                    _buildConfirmationRow(
                      "Nama Peminjam",
                      groupData['nama_user'] ?? '-',
                    ),
                    const SizedBox(height: 8),
                    _buildConfirmationRow(
                      "Nama Event",
                      groupData['nama_event'] ?? '-',
                    ),
                    const SizedBox(height: 8),
                    _buildConfirmationRow(
                      "Dikembalikan oleh",
                      currentUsername ?? 'Tidak Diketahui',
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                "Batal",
                style: TextStyle(
                  color: Color(0xFF6B7280),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001A72),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                "Ya, Konfirmasi",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        );
      },
    );

    if (konfirmasi == true) {
      _showLoadingDialog();

      try {
        String? savedUsername = await _getUsernameFromPrefs();
        String pengembalianOleh = savedUsername ?? 'Tidak Diketahui';

        for (var doc in groupDocs) {
          String pinjamanId = doc.id;
          String barangPath = doc.reference.parent.parent?.path ?? '';
          Map<String, dynamic> itemData = doc.data() as Map<String, dynamic>;

          if (barangPath.isNotEmpty) {
            // Get original status of item before borrowing
            String statusToRestore = itemData['original_status'] ?? 'available';

            await FirebaseFirestore.instance
                .doc(barangPath)
                .update({'status': statusToRestore});

            await FirebaseFirestore.instance
                .collection('history_peminjaman')
                .doc("$pinjamanId-${itemData['itemId']}")
                .set({
              'uid_user': groupData['uid_user'],
              'nama_user': groupData['nama_user'],
              'nama_event': groupData['nama_event'],
              'tanggal_peminjaman': groupData['tanggal_peminjaman'],
              'ruang_tujuan': groupData['ruang_tujuan'],
              'keterangan': groupData['keterangan'],
              'itemId': itemData['itemId'],
              'nama_barang': itemData['nama_barang'],
              'kode_barang': itemData['kode_barang'],
              'ruang_asal': itemData['ruang_asal'],
              'pengembalian_oleh': pengembalianOleh,
              'status_terakhir': statusToRestore,
              'tanggal_pengembalian': Timestamp.now(),
            });

            await FirebaseFirestore.instance
                .doc('$barangPath/pinjaman/$pinjamanId')
                .delete();

            await FirebaseFirestore.instance.collection('notifikasi').add({
              'nama_barang': itemData['nama_barang'],
              'nama_event': groupData['nama_event'],
              'nama_user': groupData['nama_user'],
              'status': 'Dikembalikan',
              'timestamp': Timestamp.now(),
              'isRead': false,
            });
          }
        }

        Navigator.of(context).pop(); // Close loading dialog
        
        // All SnackBar code has been removed
      } catch (e) {
        Navigator.of(context).pop(); // Close loading dialog
        
        // All SnackBar code has been removed
        print("Error processing return: $e"); // Added a print statement for debugging
      }
      
      // The problematic extra Navigator.pop and SnackBar line has been removed
    }
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Replace CircularProgressIndicator with Lottie animation for loading dialog
              Lottie.asset(
                'assets/animation/Verifty.json', // Update with your loading animation file
                width: 100,
                height: 100,
              ),
              const SizedBox(height: 16),
              const Text(
                "Memproses Pengembalian...",
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConfirmationRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "$label:",
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF6B7280),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
          ),
        ),
      ],
    );
  }
}