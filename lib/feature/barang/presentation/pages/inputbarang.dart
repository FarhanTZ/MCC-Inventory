import 'package:flutter/material.dart';
import '../widget/form_input_barang.dart';

class InputBarangPage extends StatelessWidget {
  const InputBarangPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 100,
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          "Penambahan Barang",
          style: TextStyle(
            color: Color(0xFF001A72),
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: FormInputBarang(),
      ),
    );
  }
}