import 'package:flutter/material.dart';

Widget labelText(String text) {
  return Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 5),
    child: Text(text, style: TextStyle(fontWeight: FontWeight.bold)),
  );
}

Widget readOnlyField(String value) {
  return TextFormField(
    initialValue: value,
    decoration: textFieldDecoration(value, isReadOnly: true),
    readOnly: true,
  );
}

Widget inputField(TextEditingController controller, String hint) {
  return TextFormField(
    controller: controller,
    decoration: textFieldDecoration(hint),
    validator: (value) => value == null || value.isEmpty ? "$hint tidak boleh kosong" : null,
  );
}

Widget datePickerField(TextEditingController tanggalPeminjamanController, BuildContext context) {
  return TextFormField(
    controller: tanggalPeminjamanController,
    readOnly: true,
    decoration: textFieldDecoration(
      "Tanggal Peminjaman",
      suffixIcon: Icon(Icons.calendar_today),
    ),
    onTap: () async {
      DateTime? pickedDate = await showDatePicker(
        context: context,  // sekarang menggunakan context yang dipassing
        initialDate: DateTime.now(),
        firstDate: DateTime(2000),
        lastDate: DateTime(2101),
      );
      if (pickedDate != null) {
        tanggalPeminjamanController.text = "${pickedDate.day}/${pickedDate.month}/${pickedDate.year}";
      }
    },
    validator: (value) => value == null || value.isEmpty ? "Tanggal Peminjaman harus dipilih" : null,
  );
}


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
