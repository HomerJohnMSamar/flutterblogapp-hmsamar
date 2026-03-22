import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';

class ViewPage extends StatefulWidget {
  final Map item;

  const ViewPage({super.key, required this.item});

  @override
  State<ViewPage> createState() => _ViewPageState();
}

class _ViewPageState extends State<ViewPage> {
  final supabase = Supabase.instance.client;

  final commentController = TextEditingController();

  List comments = [];

  File? _imageFile;
  Uint8List? _webImageBytes;
  String? _imageName;

  @override
  void initState() {
    super.initState();
    fetchComments();
  }

  Future<void> fetchComments() async {
    final response = await supabase
        .from('comments')
        .select()
        .eq('blog_id', widget.item['id'])
        .order('created_at', ascending: false);

    setState(() {
      comments = response;
    });
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);


    if (image != null) {
      setState(() {
    _imageName = image.name; // ✅ store file name
  });
      if (kIsWeb) {
        _webImageBytes = await image.readAsBytes();
      } else {
        _imageFile = File(image.path);
      }
      setState(() {});
    }
  }

  Future<String?> uploadImage() async {
    if (_imageFile == null && _webImageBytes == null) return null;

    final user = supabase.auth.currentUser;

    final fileName =
        '${user!.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';

    if (kIsWeb) {
      await supabase.storage
          .from('blog-images')
          .uploadBinary(fileName, _webImageBytes!);
    } else {
      await supabase.storage
          .from('blog-images')
          .upload(fileName, _imageFile!);
    }

    return supabase.storage.from('blog-images').getPublicUrl(fileName);
  }

  Future<void> addComment() async {
    final user = supabase.auth.currentUser;

    final imageUrl = await uploadImage();

    await supabase.from('comments').insert({
      'blog_id': widget.item['id'],
      'user_id': user!.id,
      'content': commentController.text,
      'image_url': imageUrl,
    });

    commentController.clear();
    _imageFile = null;
    _webImageBytes = null;

    await fetchComments();
  }

  Future<void> deleteComment(String id) async {
    await supabase.from('comments').delete().eq('id', id);
    await fetchComments();
  }

  Future<void> updateComment(Map comment) async {
    final controller = TextEditingController(text: comment['content']);

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Edit Comment"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: controller),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: pickImage,
                child: const Text("Change Image"),
              )
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final imageUrl = await uploadImage();

                await supabase.from('comments').update({
                  'content': controller.text,
                  'image_url': imageUrl ?? comment['image_url'],
                }).eq('id', comment['id']);

                Navigator.pop(context);
                fetchComments();
              },
              child: const Text("Update"),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("View Blog")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            // 🔹 BLOG CONTENT
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.item['title'] ?? '',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 10),

            Align(
              alignment: Alignment.centerLeft,
              child: Text(widget.item['content'] ?? ''),
            ),

            const SizedBox(height: 20),

            if (widget.item['image_url'] != null)
              Image.network(widget.item['image_url'], height: 200),

            const Divider(),

            // 🔹 COMMENT INPUT
            TextField(
              controller: commentController,
              decoration: const InputDecoration(labelText: "Write a comment"),
            ),

            Row(
              children: [
                ElevatedButton(
                  onPressed: addComment,
                  child: const Text("Comment"),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: pickImage,
                  child: const Text("Attach Image"),
                ),
              ],
            ),
            if (_imageName != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft, // 👈 forces left
              child: Text("Image file: $_imageName"),
            ),
          ),
          

            const SizedBox(height: 10),

            // 🔹 COMMENTS LIST
            Expanded(
              child: ListView.builder(
                itemCount: comments.length,
                itemBuilder: (context, index) {
                  final c = comments[index];

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c['content'] ?? ''),

                          if (c['image_url'] != null)
                            Image.network(c['image_url'], height: 100),

                          Row(
                            children: [
                              TextButton(
                                onPressed: () => updateComment(c),
                                child: const Text("EDIT"),
                              ),
                              TextButton(
                                onPressed: () => deleteComment(c['id']),
                                child: const Text("DELETE"),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}