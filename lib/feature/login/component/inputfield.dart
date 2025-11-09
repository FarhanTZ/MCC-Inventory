import 'package:flutter/material.dart';

class InputFields extends StatelessWidget {
  final TextEditingController usernameController;
  final TextEditingController passwordController;

  const InputFields({
    super.key,
    required this.usernameController,
    required this.passwordController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CustomTextField(
          controller: usernameController,
          icon: Icons.person_2_outlined,
          hintText: 'Username',
          iconColor: Colors.grey,
        ),
        const SizedBox(height: 20),
        CustomTextField(
          controller: passwordController,
          icon: Icons.lock_outline,
          hintText: 'Password',
          obscureText: true,
          iconColor: Colors.grey,
        ),
      ],
    );
  }
}

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final IconData icon;
  final String hintText;
  final bool obscureText;
  final Color iconColor;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.icon,
    required this.hintText,
    this.obscureText = false,
    this.iconColor = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: InputDecoration(
        suffixIcon: Icon(icon, color: iconColor),
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey.shade500),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
