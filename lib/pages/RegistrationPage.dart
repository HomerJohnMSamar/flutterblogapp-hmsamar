import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';


class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final supabase = Supabase.instance.client;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();

  String? _imageUrl;

  String? _DpImageName;
  File? _DpImageFile;
  Uint8List? _DpWebImageBytes;

  Future<void> registerUser() async {
    try {
      // ✅ STEP 1: Sign up FIRST
      final response = await supabase.auth.signUp(
        email: emailController.text,
        password: passwordController.text,
      );

      final user = response.user;

      if (user == null) {
        throw Exception("User not created");
      }

      // ✅ STEP 2: Upload image AFTER signup
      if (_DpImageFile != null || _DpWebImageBytes != null) {
        final fileName =
            '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';

        if (kIsWeb && _DpWebImageBytes != null) {
          await supabase.storage
              .from('blog-images')
              .uploadBinary(fileName, _DpWebImageBytes!);
        } else if (_DpImageFile != null) {
          await supabase.storage
              .from('blog-images')
              .upload(fileName, _DpImageFile!);
        }

        _imageUrl =
            supabase.storage.from('blog-images').getPublicUrl(fileName);
      }

      // ✅ STEP 3: Save extra user data (display name + avatar)
      await supabase.from('items').insert({
        'id': user.id,
        'display_name': nameController.text,
        'dpimage_url': _imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
        'user_id': user.id,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Registration Successful")),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }

    setState(() {
      emailController.clear();
      passwordController.clear();
      nameController.clear();
      _DpImageFile = null;
      _DpWebImageBytes = null;
      _DpImageName = null;
    });
  }

  Future<void> pickImage() async {
    final ImagePicker _picker = ImagePicker();
    final XFile? image =
        await _picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _DpImageName = image.name;
      });

      if (kIsWeb) {
        final bytes = await image.readAsBytes();
        setState(() {
          _DpWebImageBytes = bytes;
        });
      } else {
        setState(() {
          _DpImageFile = File(image.path);
        });
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Register"),
      ),
      body: Center(
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: "Display Name",
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: "Email",
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: "Password",
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 15),

                  ElevatedButton(
                    onPressed: pickImage,
                    child: const Text("Upload Profile Picture"),
                  ),

                  if (_DpImageName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text("Selected: $_DpImageName"),
                      
                    ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: registerUser,
                      child: const Text("Register"),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}