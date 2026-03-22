import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;

class PaginationPage extends StatefulWidget {
  const PaginationPage({super.key});

  @override
  State<PaginationPage> createState() => _PaginationPageState();
}

class _PaginationPageState extends State<PaginationPage> {
  final supabase = Supabase.instance.client;

  final titleController = TextEditingController();
  final contentController = TextEditingController();

  File? imageFile;
  List items = [];

  int page = 0;
  final int limit = 4;

  @override
  void initState() {
    super.initState();
    fetchItems();
  }

  // Fetch blog posts with pagination
  Future fetchItems() async {
    try {
      final data = await supabase
          .from('items')
          .select()
          .range(page * limit, (page * limit) + limit - 1)
          .order('updated_at', ascending: false);

      setState(() {
        items = data;
      });
    } catch (e) {
      debugPrint("Fetch items error: $e");
    }
  }

  // Pick image from gallery
  Future pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        imageFile = File(picked.path);
      });
    }
  }

  // Upload image with Windows-safe and policy-compatible approach
  Future<String?> uploadImagePlatformAware(File file) async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;

    final userId = user.id;
    final fileName = "$userId/${DateTime.now().millisecondsSinceEpoch}.jpg";
    final bytes = await file.readAsBytes();

    try {
      if (kIsWeb || !(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
        // Mobile / web: use SDK
        await supabase.storage.from('blog-images').uploadBinary(
              fileName,
              bytes,
              fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
            );
        return supabase.storage.from('blog-images').getPublicUrl(fileName);
      } else {
        // Desktop: use REST API
        final supabaseUrl = 'https://rvougnfoxejnrbmzanat.supabase.co';
        final supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJ2b3VnbmZveGVqbnJibXphbmF0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjgzMzU4MTAsImV4cCI6MjA4MzkxMTgxMH0.AtpF6rcotAgpv5DL5QJ1aHKYmleS61qiE0Bm4bHlWBo';
        final uri = Uri.parse('$supabaseUrl/storage/v1/object/blog-images/$fileName');

        final request = http.Request('POST', uri);
        request.headers['apikey'] = supabaseKey;
        request.headers['Authorization'] =
            'Bearer ${supabase.auth.currentSession?.accessToken}';
        request.headers['Content-Type'] = 'image/jpeg';
        request.bodyBytes = bytes;

        final response = await request.send();
        if (response.statusCode == 200 || response.statusCode == 201) {
          return '$supabaseUrl/storage/v1/object/public/blog-images/$fileName';
        } else {
          debugPrint('Desktop upload failed: ${response.statusCode}');
          return null;
        }
      }
    } catch (e) {
      debugPrint("Upload error: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Image upload failed: $e")));
      return null;
    }
  }

  // Create blog post
  Future createItem() async {
    try {
      if (titleController.text.isEmpty || contentController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Title and Content are required")));
        return;
      }

      final user = supabase.auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("User not logged in")));
        return;
      }

      String? imageUrl;
      if (imageFile != null) {
        imageUrl = await uploadImagePlatformAware(imageFile!);
      }

      await supabase.from('items').insert({
        'title': titleController.text,
        'content': contentController.text,
        'image_url': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
        'user_id': user.id,
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Blog posted successfully")));

      // Clear fields
      titleController.clear();
      contentController.clear();
      imageFile = null;

      fetchItems();
    } catch (e) {
      debugPrint("Create item error: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void nextPage() {
    page++;
    fetchItems();
  }

  void prevPage() {
    if (page > 0) {
      page--;
      fetchItems();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Blog")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: "Title",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: contentController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Content",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ElevatedButton(
                  onPressed: pickImage,
                  child: const Text("Upload Image"),
                ),
                const SizedBox(width: 10),
                if (imageFile != null) const Text("Image Selected"),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: createItem,
              child: const Text("Post"),
            ),
            const SizedBox(height: 30),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.8,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item['image_url'] != null)
                        Image.network(
                          item['image_url'],
                          height: 100,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          item['title'] ?? "",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          item['content'] ?? "",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(onPressed: prevPage, child: const Text("Prev")),
                const SizedBox(width: 20),
                ElevatedButton(onPressed: nextPage, child: const Text("Next")),
              ],
            )
          ],
        ),
      ),
    );
  }
}