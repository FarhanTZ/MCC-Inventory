import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mcc_inventory/feature/barang/presentation/pages/pinjamanbarang.dart';
import 'package:mcc_inventory/feature/barang/presentation/services/firestore_service.dart';
import '../services/InventoryService.dart';
import 'package:mcc_inventory/feature/home/pages/history_page.dart';
import 'package:badges/badges.dart' as badges;
import 'package:mcc_inventory/feature/notification/pages/notification.dart';

class InventoryListPage extends StatefulWidget {
  final String? selectedCategoryId;
  final Function(String?) onCategorySelected;
  final String username;

  const InventoryListPage({
    super.key,
    required this.selectedCategoryId,
    required this.onCategorySelected,
    required this.username,
  });

  @override
  _InventoryListPageState createState() => _InventoryListPageState();
}

class _InventoryListPageState extends State<InventoryListPage>
    with AutomaticKeepAliveClientMixin {
  final InventoryService _inventoryService = InventoryService();
  String searchQuery = "";
  final Map<String, Map<String, dynamic>> _selectedItems = {};
  String? selectedStatusFilter;
  int _notificationCount = 0;

  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _listenNotificationCount();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _listenNotificationCount() {
    FirebaseFirestore.instance
        .collection('notifikasi')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
      setState(() {
        _notificationCount = snapshot.docs.length;
      });
    });
  }

  Future<void> _markNotificationsAsRead() async {
    final querySnapshot = await FirebaseFirestore.instance
        .collection('notifikasi')
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in querySnapshot.docs) {
      await doc.reference.update({'isRead': true});
    }
  }

  IconData _getIconForCategory(String categoryId) {
    return FirestoreService.categoryIcons[categoryId] ?? Icons.category;
  }

  Future<void> _updateStatus(
      String categoryId, String itemId, String newStatus) async {
    try {
      await _inventoryService.updateItemStatus(categoryId, itemId, newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status berhasil diubah menjadi $newStatus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah status: $e')),
        );
      }
    }
  }

  void _showStatusFilterDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text("Pilih Status"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text("All"),
                onTap: () {
                  setState(() {
                    selectedStatusFilter = null;
                  });
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                title: Text("Available"),
                onTap: () {
                  setState(() {
                    selectedStatusFilter = 'available';
                  });
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                title: Text("Ongoing"),
                onTap: () {
                  setState(() {
                    selectedStatusFilter = 'ongoing';
                  });
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                title: Text("Missing"),
                onTap: () {
                  setState(() {
                    selectedStatusFilter = 'missing';
                  });
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                title: Text("Permanent"),
                onTap: () {
                  setState(() {
                    selectedStatusFilter = 'permanent';
                  });
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggleItemSelection(String itemId, Map<String, dynamic> barangData) {
    setState(() {
      if (_selectedItems.containsKey(itemId)) {
        _selectedItems.remove(itemId);
      } else {
        _selectedItems[itemId] = barangData;
      }
    });
  }

  void _handleCategorySelection(String? categoryId) {
    if (widget.selectedCategoryId != categoryId) {
      widget.onCategorySelected(categoryId);
    }
  }

  void _showStatusChangeDialog(
      String categoryId, String itemId, String currentStatus) {
    if (categoryId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                "Tidak dapat mengubah status: ID kategori tidak ditemukan")),
      );
      return;
    }

    List<String> statusOptions = ['available', 'missing', 'permanent'];
    String selectedStatus = currentStatus;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Ubah Status"),
          backgroundColor: Colors.white,
          content: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Pilih status baru:"),
                  DropdownButton<String>(
                    value: selectedStatus,
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() {
                          selectedStatus = newValue;
                        });
                      }
                    },
                    items: statusOptions
                        .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child:
                            Text(value[0].toUpperCase() + value.substring(1)),
                      );
                    }).toList(),
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text("Batal"),
            ),
            TextButton(
              onPressed: () {
                if (selectedStatus.isNotEmpty) {
                  _updateStatus(categoryId, itemId, selectedStatus);
                }
                Navigator.of(context).pop();
              },
              child: Text("Ubah"),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryCard(
      {required String name,
      required IconData icon,
      required bool isSelected,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: isSelected ? Color(0xFF001A72) : const Color(0xFFF8F9FA),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: Color(0xFF001A72),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    spreadRadius: 2,
                    blurRadius: 5,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: isSelected ? const Color(0xFFF8F9FA) : Color(0xFF001A72),
                  size: 30,
                ),
              ),
            ),
            SizedBox(height: 8),
            Text(
              name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Color(0xFF001A72) : Colors.black,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Blue Background Container for Top Section
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Color(0xFF001A72), // Deep blue background
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header section with Notification Icon
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Welcome ${widget.username}",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              "What do you want to learn today?",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Notification Icon
                      badges.Badge(
                        showBadge: _notificationCount > 0,
                        badgeContent: Text(
                          '$_notificationCount',
                          style: TextStyle(color: Colors.white, fontSize: 10),
                        ),
                        position: badges.BadgePosition.topEnd(top: -5, end: -5),
                        badgeStyle: badges.BadgeStyle(
                          badgeColor: Colors.red,
                          shape: badges.BadgeShape.circle,
                          padding: const EdgeInsets.all(6),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.notifications_on_outlined,
                              color: Colors.white),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      const NotificationPage()),
                            );

                            try {
                              await _markNotificationsAsRead();
                            } catch (e) {
                              print('Gagal memperbarui notifikasi: $e');
                            }
                          },
                        ),
                      ),
                      // SizedBox(width: 12,),
                      // Profile Icon
                      // CircleAvatar(
                      //   radius: 24,
                      //   backgroundColor: Colors.white24,
                      //   child:
                      //       Icon(Icons.person, size: 24, color: Colors.white),
                      // ),
                    ],
                  ),
                  SizedBox(height: 25),

                  // Search and Filter section
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                spreadRadius: 3,
                                blurRadius: 7,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: "Cari barang...",
                              prefixIcon: const Icon(Icons.search,
                                  color: Color(0xFF001A72)),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                            onChanged: (value) {
                              setState(() {
                                searchQuery = value.toLowerCase();
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              spreadRadius: 3,
                              blurRadius: 7,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon:
                              Icon(Icons.filter_list, color: Color(0xFF001A72)),
                          onPressed: _showStatusFilterDialog,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Status filter chips
                  SizedBox(
                    height: 50,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FilterChip(
                            label: Row(
                              children: [
                                Icon(Icons.check_circle,
                                    size: 18, color: Colors.green),
                                SizedBox(width: 5),
                                Text(
                                  "Available",
                                  style: TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                            selected: selectedStatusFilter == 'available',
                            onSelected: (selected) {
                              setState(() {
                                selectedStatusFilter =
                                    selected ? 'available' : null;
                              });
                            },
                            backgroundColor: Colors.white24,
                            selectedColor: Colors.white38,
                            checkmarkColor: Colors.green,
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FilterChip(
                            label: Row(
                              children: [
                                Icon(Icons.access_time,
                                    size: 18, color: Colors.orange),
                                SizedBox(width: 5),
                                Text(
                                  "Ongoing",
                                  style: TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                            selected: selectedStatusFilter == 'ongoing',
                            onSelected: (selected) {
                              setState(() {
                                selectedStatusFilter =
                                    selected ? 'ongoing' : null;
                              });
                            },
                            backgroundColor: Colors.white24,
                            selectedColor: Colors.white38,
                            checkmarkColor: Colors.orange,
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FilterChip(
                            label: Row(
                              children: [
                                Icon(Icons.lock, size: 18, color: Colors.blue),
                                SizedBox(width: 5),
                                Text(
                                  "Permanent",
                                  style: TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                            selected: selectedStatusFilter == 'permanent',
                            onSelected: (selected) {
                              setState(() {
                                selectedStatusFilter =
                                    selected ? 'permanent' : null;
                              });
                            },
                            backgroundColor: Colors.white24,
                            selectedColor: Colors.white38,
                            checkmarkColor: Colors.blue,
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FilterChip(
                            label: Row(
                              children: [
                                Icon(Icons.error, size: 18, color: Colors.red),
                                SizedBox(width: 5),
                                Text(
                                  "Missing",
                                  style: TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                            selected: selectedStatusFilter == 'missing',
                            onSelected: (selected) {
                              setState(() {
                                selectedStatusFilter =
                                    selected ? 'missing' : null;
                              });
                            },
                            backgroundColor: Colors.white24,
                            selectedColor: Colors.white38,
                            checkmarkColor: Colors.red,
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Categories and Items sections remain mostly the same
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                "Kategori Barang",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF001A72),
                ),
              ),
            ),

            const SizedBox(height: 10),

            RepaintBoundary(
              child: StreamBuilder<QuerySnapshot>(
                stream: _inventoryService.getCategories(),
                builder: (context, categorySnapshot) {
                  if (categorySnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!categorySnapshot.hasData ||
                      categorySnapshot.data!.docs.isEmpty) {
                    return const Center(
                        child: Text("Tidak ada kategori yang tersedia"));
                  }

                  var categoryDocs = categorySnapshot.data!.docs;

                  return SizedBox(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: categoryDocs.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _buildCategoryCard(
                              name: "All",
                              icon: Icons.list,
                              isSelected: widget.selectedCategoryId == null,
                              onTap: () => _handleCategorySelection(null));
                        } else {
                          var categoryDoc = categoryDocs[index - 1];
                          String categoryId = categoryDoc.id;
                          String categoryName = categoryDoc.get('name') ??
                              "Kategori Tidak Diketahui";

                          IconData icon = _getIconForCategory(categoryId);

                          return _buildCategoryCard(
                              name: categoryName,
                              icon: icon,
                              isSelected:
                                  widget.selectedCategoryId == categoryId,
                              onTap: () =>
                                  _handleCategorySelection(categoryId));
                        }
                      },
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                "List Barang",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF001A72),
                ),
              ),
            ),

            const SizedBox(height: 10),

            RepaintBoundary(
              child: StreamBuilder<QuerySnapshot>(
                stream: widget.selectedCategoryId == null
                    ? _inventoryService.getAllItems()
                    : _inventoryService
                        .getItemsByCategory(widget.selectedCategoryId!),
                builder: (context, barangSnapshot) {
                  if (barangSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!barangSnapshot.hasData ||
                      barangSnapshot.data!.docs.isEmpty) {
                    return const Center(
                        child: Text("Belum ada barang dalam kategori ini"));
                  }
                  var barangDocs = barangSnapshot.data!.docs;

                  var filteredDocs = barangDocs.where((doc) {
                    var barangData = doc.data() as Map<String, dynamic>;
                    var namaBarang =
                        (barangData['nama_barang']?.toString() ?? "")
                            .toLowerCase();
                    var status = barangData['status'] ?? 'available';
                    return namaBarang.contains(searchQuery) &&
                        (selectedStatusFilter == null ||
                            status == selectedStatusFilter);
                  }).toList();

                  return ListView.builder(
                    key: PageStorageKey('inventory_items'),
                    itemCount: filteredDocs.length,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      var doc = filteredDocs[index];
                      var barangData = doc.data() as Map<String, dynamic>;
                      String status = barangData['status'] ?? 'available';

                      // Get the actual category ID for this item
                      String actualCategoryId = widget.selectedCategoryId ??
                          (barangData['categoryId'] ?? '');

                      // Determine the icon based on the category
                      IconData itemIcon = _getIconForCategory(actualCategoryId);

                      // Determine status color
                      Color statusColor;
                      switch (status) {
                        case 'available':
                          statusColor = const Color(0xFF4ADE80); // Green
                          break;
                        case 'ongoing':
                          statusColor = const Color(0xFFFFB020); // Yellow
                          break;
                        case 'missing':
                          statusColor = const Color(0xFFF87171); // Red
                          break;
                        case 'permanent':
                          statusColor = const Color(0xFF60A5FA); // Blue
                          break;
                        default:
                          statusColor = Colors.grey;
                      }

                      String itemId = doc.id;
                      bool isSelected = _selectedItems.containsKey(itemId);

                      // Redesigned Card With Circular Avatar
                      return Card(
                        key: ValueKey<String>(itemId),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        elevation: 3,
                        shadowColor: Colors.black26,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: status == 'ongoing'
                                ? const Color(0xFFE5E7EB)
                                : status == 'missing'
                                    ? const Color(0xFFFECACA)
                                    : Colors.transparent,
                            width: 1,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: status == 'ongoing'
                                ? const Color(0xFFF9FAFB)
                                : Colors.white,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Main Content Row - Avatar + Details
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Selection Checkbox
                                    GestureDetector(
                                      onTap: status == 'ongoing' ||
                                              status == 'missing'
                                          ? null
                                          : () => _toggleItemSelection(
                                              itemId, barangData),
                                      child: AnimatedContainer(
                                        duration: Duration(milliseconds: 200),
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFF001A72)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: const Color(0xFF001A72),
                                            width: 2,
                                          ),
                                        ),
                                        child: isSelected
                                            ? Icon(Icons.check,
                                                color: Colors.white, size: 16)
                                            : null,
                                      ),
                                    ),

                                    // Circular Avatar
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                      child: CircleAvatar(
                                        radius: 28,
                                        backgroundColor: status == 'ongoing' ||
                                                status == 'missing'
                                            ? const Color(0xFFE5E7EB)
                                            : const Color(0xFFE6F0FF),
                                        child: Icon(
                                          itemIcon,
                                          color: status == 'ongoing' ||
                                                  status == 'missing'
                                              ? Colors.grey
                                              : const Color(0xFF001A72),
                                          size: 28,
                                        ),
                                      ),
                                    ),

                                    // Item Details
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Item Name
                                          Text(
                                            barangData['nama_barang'] ??
                                                'Nama Tidak Diketahui',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: status == 'ongoing'
                                                  ? const Color(0xFF6B7280)
                                                  : const Color(0xFF1F2937),
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          // Item Details
                                          Text(
                                            "ID: ${barangData['kode_barang']} - Ruang: ${barangData['ruangan_asal']} - Stok: ${barangData['stock'] ?? 1}",
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: status == 'ongoing'
                                                  ? const Color(0xFF9CA3AF)
                                                  : const Color(0xFF6B7280),
                                            ),
                                          ),
                                          // Description
                                          if (barangData['deskripsi'] != null &&
                                              barangData['deskripsi']
                                                  .isNotEmpty)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 4),
                                              child: Text(
                                                barangData['deskripsi'],
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: Color(0xFF6B7280),
                                                  fontStyle: FontStyle.italic,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),

                                    // Status Chip - Right Side
                                    GestureDetector(
                                      onTap: () {
                                        if (status == 'ongoing') {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Status "ongoing" tidak dapat diubah.'),
                                              backgroundColor:
                                                  const Color(0xFF001A72),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          );
                                        } else {
                                          String? categoryPath;
                                          if (widget.selectedCategoryId ==
                                                  null &&
                                              doc.reference != null) {
                                            categoryPath = doc.reference.path
                                                .split('/')[1];
                                          }

                                          String itemCategoryId =
                                              widget.selectedCategoryId ??
                                                  categoryPath ??
                                                  actualCategoryId;

                                          _showStatusChangeDialog(
                                              itemCategoryId, itemId, status);
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: statusColor,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          status[0].toUpperCase() +
                                              status.substring(1),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // Divider
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: Divider(
                                      height: 1,
                                      color: const Color(0xFFE5E7EB)),
                                ),

                                // Action Buttons
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    // History Button
                                    ElevatedButton(
                                      onPressed: () {
                                        if (itemId.isNotEmpty) {
                                          String? categoryPath;
                                          if (widget.selectedCategoryId ==
                                                  null &&
                                              doc.reference != null) {
                                            categoryPath = doc.reference.path
                                                .split('/')[1];
                                          }

                                          String itemCategoryId =
                                              widget.selectedCategoryId ??
                                                  categoryPath ??
                                                  actualCategoryId;

                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => HistoryPage(
                                                categoryId: itemCategoryId,
                                                itemId: itemId,
                                              ),
                                            ),
                                          );
                                        } else {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text("Item ID kosong"),
                                              backgroundColor:
                                                  const Color(0xFF001A72),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF001A72),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 8),
                                        elevation: 0,
                                      ),
                                      child: Text(
                                        "Riwayat Detail",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _selectedItems.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PinjamanbarangPage(
                      selectedBarangData: _selectedItems.values.toList(),
                    ),
                  ),
                ).then((_) {
                  setState(() {
                    _selectedItems.clear();
                  });
                });
              },
              label: Text(
                "Pinjaman (${_selectedItems.length})",
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Color(0xFF001A72),
              icon: const Icon(Icons.shopping_cart, color: Colors.white),
            )
          : null,
    );
  }
}
