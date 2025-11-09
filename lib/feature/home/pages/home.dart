import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mcc_inventory/feature/history/history.dart';
import 'package:mcc_inventory/feature/home/pages/InventoryListPage.dart';
import 'package:mcc_inventory/feature/profile/profile.dart';
import '../../aktivity/aktivity_page.dart';
import '../../barang/presentation/pages/inputbarang.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  String? selectedCategoryId;
  String? currentUsername;
  late PageController _pageController;
  // Animation controller for enhanced transitions
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    _fetchUsername();
    
    // Initialize animation controller
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _fetchUsername() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (userDoc.exists && userDoc.data() != null) {
          setState(() {
            currentUsername = userDoc['username'] ?? "Guest";
          });
        }
      } catch (e) {
        print("Error mengambil username: $e");
      }
    }
  }

  void _onCategorySelected(String? categoryId) {
    setState(() {
      selectedCategoryId = categoryId;
    });
  }

  // Custom page transition
void _navigateToPage(int index) {
  if (_selectedIndex == index) return; // <-- Tambahkan ini biar gak dobel klik ke page yang sama

  // Reset and play animation
  _animationController.reset();
  _animationController.forward();
  
  setState(() {
    _selectedIndex = index;
  });

  _pageController.animateToPage(
    index,
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeInOutCubic,
  );
}


  // Add a bounce effect when page is changed
  void _onPageChanged(int index) {
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
      _animationController.reset();
      _animationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.scale(
            scale: 1.0 + (0.1 * _animationController.value),
            child: FloatingActionButton(
              onPressed: () {
                // Add hero animation for page transition
                Navigator.of(context).push(
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) => InputBarangPage(),
                    transitionsBuilder: (context, animation, secondaryAnimation, child) {
                      var begin = const Offset(0.0, 1.0);
                      var end = Offset.zero;
                      var curve = Curves.easeOutQuint;
                      var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                      return SlideTransition(
                        position: animation.drive(tween),
                        child: FadeTransition(
                          opacity: animation,
                          child: child,
                        ),
                      );
                    },
                    transitionDuration: const Duration(milliseconds: 500),
                  ),
                );
              },
              backgroundColor: const Color(0xFF001A72),
              mini: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Icon(Icons.add, color: Colors.white),
            ),
          );
        },
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _fadeAnimation,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: PageView(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                physics: const CustomScrollPhysics(), // Custom physics for smoother scrolling
                children: [
                  InventoryListPage(
                    username: currentUsername ?? "Guest",
                    selectedCategoryId: selectedCategoryId,
                    onCategorySelected: _onCategorySelected,
                  ),
                  AktivityPage(),
                  HistoryPage(),
                  ProfilePage(),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.transparent,
          boxShadow: [
            BoxShadow(
              color: Colors.transparent,
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: CurvedNavigationBar(
          backgroundColor: Colors.white,
          color: const Color(0xFF001A72),
          buttonBackgroundColor: const Color(0xFF001A72),
          height: 60,
          animationDuration: const Duration(milliseconds: 300), // Slightly longer for smoother animation
          animationCurve: Curves.easeInOutCubic, // Smoother curve
          index: _selectedIndex,
          items: const [
            Icon(Icons.home, size: 30, color: Colors.white),
            Icon(Icons.directions_run, size: 30, color: Colors.white),
            Icon(Icons.history_outlined, size: 30, color: Colors.white),
            Icon(Icons.person_3, size: 30, color: Colors.white),
          ],
          onTap: _navigateToPage,
        ),
      ),
    );
  }
}

// Custom scroll physics for smoother page transitions
class CustomScrollPhysics extends ScrollPhysics {
  const CustomScrollPhysics({super.parent});

  @override
  CustomScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return CustomScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  SpringDescription get spring => const SpringDescription(
        mass: 80,
        stiffness: 100,
        damping: 1,
      );
}