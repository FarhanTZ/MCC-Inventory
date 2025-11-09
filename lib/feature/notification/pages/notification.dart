import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:badges/badges.dart' as badges;

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  int limit = 10;
  bool isLoadingMore = false;
  int totalNotifications = 0;
  int unreadCount = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _getTotalNotifications();
    _getUnreadNotificationsCount();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _getTotalNotifications() async {
    var count = await FirebaseFirestore.instance.collection('notifikasi').count().get();
    setState(() {
      totalNotifications = count.count ?? 0;
    });
  }

  void _getUnreadNotificationsCount() {
    FirebaseFirestore.instance
        .collection('notifikasi')
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
      setState(() {
        unreadCount = snapshot.docs.length;
      });
    });
  }

  Future<void> _markAllAsRead() async {
    var batch = FirebaseFirestore.instance.batch();
    var query = await FirebaseFirestore.instance
        .collection('notifikasi')
        .where('read', isEqualTo: false)
        .get();

    for (var doc in query.docs) {
      batch.update(doc.reference, {'read': true});
    }

    await batch.commit();
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'ongoing':
      case 'dipinjam':
        return Colors.amber.shade700;
      case 'done':
      case 'dikembalikan':
        return Colors.blue.shade600;
      default:
        return Colors.grey.shade500;
    }
  }

  IconData getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'ongoing':
      case 'dipinjam':
        return Icons.hourglass_top_rounded;
      case 'done':
      case 'dikembalikan':
        return Icons.check_circle_outline_rounded;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  String formatDate(DateTime date) {
    return DateFormat('dd MMMM yyyy', 'id').format(date);
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 && !isLoadingMore) {
      loadMore();
    }
  }

  Future<void> loadMore() async {
    if (limit >= totalNotifications) return;
    setState(() {
      isLoadingMore = true;
    });
    await Future.delayed(const Duration(seconds: 1));
    setState(() {
      limit += 10;
      isLoadingMore = false;
    });
  }

  Widget shimmerLoadingCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(
          width: double.infinity,
          height: 90,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF001A72),
          ),
        ),
        actions: [
          badges.Badge(
            showBadge: unreadCount > 0,
            position: badges.BadgePosition.topEnd(top: -4, end: -4),
            badgeContent: Text(
              unreadCount.toString(),
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
            ),
            badgeStyle: badges.BadgeStyle(
              padding: const EdgeInsets.all(5),
              badgeColor: Colors.red,
              borderSide: const BorderSide(color: Colors.white, width: 1),
            ),
            child: IconButton(
              icon: const Icon(Icons.mark_email_read_outlined, color: Colors.grey),
              onPressed: () async {
                await _markAllAsRead();
              },
            ),
          ),
        ],
      ),
      body: totalNotifications == 0
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    "Belum ada notifikasi",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('notifikasi')
                  .orderBy('timestamp', descending: true)
                  .limit(limit)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 5,
                    itemBuilder: (context, index) => shimmerLoadingCard(),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text("Tidak ada notifikasi"),
                  );
                }

                List<QueryDocumentSnapshot> docs = snapshot.data!.docs;
                Map<String, List<QueryDocumentSnapshot>> groupedByDate = {};

                // Group notifications by date
                for (var doc in docs) {
                  var data = doc.data() as Map<String, dynamic>;
                  var timestamp = data['timestamp'] as Timestamp;
                  var date = timestamp.toDate();
                  String currentDate = formatDate(date);
                  
                  if (!groupedByDate.containsKey(currentDate)) {
                    groupedByDate[currentDate] = [];
                  }
                  groupedByDate[currentDate]!.add(doc);
                }

                // Create a flat list of widgets maintaining date groups
                List<Widget> notificationWidgets = [];
                groupedByDate.forEach((date, dateGroup) {
                  notificationWidgets.add(
                    Text(
                      date,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF001A72),
                      ),
                    ),
                  );
                  notificationWidgets.add(const SizedBox(height: 8));
                  
                  for (var doc in dateGroup) {
                    var data = doc.data() as Map<String, dynamic>;
                    var timestamp = data['timestamp'] as Timestamp;
                    var date = timestamp.toDate();
                    var status = data['status'] ?? '-';
                    var waktu = timeago.format(date, locale: 'id');
                    Color statusColor = getStatusColor(status);

                    notificationWidgets.add(
                      Card(
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: statusColor, width: 1.4),
                        ),
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  getStatusIcon(status),
                                  color: statusColor,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            data['nama_user'] ?? '-',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          waktu,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      "${data['nama_barang'] ?? '-'} telah ${data['status'] ?? '-'}",
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.bottomRight,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: statusColor,
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          status.toUpperCase(),
                                          style: TextStyle(
                                            color: statusColor == Colors.amber.shade700
                                                ? Colors.black
                                                : Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                });

                // Add loading indicators if more data is being loaded
                if (isLoadingMore) {
                  notificationWidgets.addAll([
                    shimmerLoadingCard(),
                    shimmerLoadingCard(),
                  ]);
                }

                return ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  children: notificationWidgets,
                );
              },
            ),
    );
  }
}