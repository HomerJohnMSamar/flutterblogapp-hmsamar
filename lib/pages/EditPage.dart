import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';

class EditPage extends StatefulWidget {
  final Map item;

  const EditPage({super.key, required this.item});

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  final supabase = Supabase.instance.client;

  late TextEditingController titleController;
  late TextEditingController contentController;

  late String? _imageUrl;
  late File? _imageFile;
  late String? _imageName;
  late Uint8List? _webImageBytes;

  @override
  void initState() {
    super.initState();

    titleController = TextEditingController(text: widget.item['title']);
    contentController = TextEditingController(text: widget.item['content']);

    _imageUrl = widget.item['image_url']; // ✅ existing image
    _imageFile = null;
    _webImageBytes = null;
    _imageName = null;
}

  Future<void> updateItem() async {
  final user = supabase.auth.currentUser;
  if (user == null) return;

  String? imageUrl = _imageUrl;

  try {
    // ✅ Upload new image if selected
    if (_imageFile != null || _webImageBytes != null) {
      final fileName =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';

      if (kIsWeb && _webImageBytes != null) {
        await supabase.storage
            .from('blog-images')
            .uploadBinary(fileName, _webImageBytes!);
      } else if (_imageFile != null) {
        await supabase.storage
            .from('blog-images')
            .upload(fileName, _imageFile!);
      }

      imageUrl =
          supabase.storage.from('blog-images').getPublicUrl(fileName);
    }

    // ✅ Update DB
    await supabase.from('items').update({
      'title': titleController.text,
      'content': contentController.text,
      'image_url': imageUrl,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', widget.item['id']);

    Navigator.pop(context, {
    'id': widget.item['id'],
    'title': titleController.text,
    'content': contentController.text,
    'image_url': imageUrl,
});

  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Update failed: $e")),
    );
  }
}



Future<void> pickImage() async {
    final ImagePicker _picker = ImagePicker();

    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
  setState(() {
    _imageName = image.name; // ✅ store file name
  });

  if (kIsWeb) {
    final bytes = await image.readAsBytes();
    setState(() {
      _webImageBytes = bytes;
    });
  } else {
    setState(() {
      _imageFile = File(image.path);
    });
  }
}
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Blog")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: titleController),
            const SizedBox(height: 10),

            TextField(controller: contentController),
            const SizedBox(height: 10),

            // 🔽 SHOW IMAGE PREVIEW
            if (_webImageBytes != null)
              Image.memory(_webImageBytes!, height: 600)
            else if (_imageFile != null)
              Image.file(_imageFile!, height: 600)
            else if (_imageUrl != null)
              Image.network(_imageUrl!, height: 600),

            const SizedBox(height: 10),

            // 🔽 FILE NAME
            if (_imageName != null)
              Text("Image file: $_imageName"),

            const SizedBox(height: 10),

            // 🔽 PICK IMAGE BUTTON
            ElevatedButton(
              onPressed: pickImage,
              child: const Text("Change Image"),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: updateItem,
              child: const Text("Save"),
            ),
          ],
        )
      ),
    );
  }
}