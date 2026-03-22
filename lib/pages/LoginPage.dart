import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart'; // for kIsWeb
import 'package:flutter_application_2/pages/EditPage.dart';
import 'package:flutter_application_2/pages/ViewPage.dart';


class Loginpage extends StatefulWidget {
  const Loginpage({super.key});

  @override
  State<Loginpage> createState() => _LoginpageState();


  
}

class _LoginpageState extends State<Loginpage> {

  final supabase = Supabase.instance.client;

  final titleController = TextEditingController();
  final contentController = TextEditingController();
  final nameController = TextEditingController();
  
  String? _DpImageUrl;
  File? _DpImageFile;
  Uint8List? _DpWebImageBytes;

  String? _imageUrl;


  File? _imageFile;
  Uint8List? _webImageBytes;
  String? _imageName;


  
  int page = 0;
  List items = [];

  @override
  void initState() {
    super.initState();
    fetchItems(page);
  }

Future<void> fetchItems(int newPage) async {
  final user = supabase.auth.currentUser;
  if (user == null) return;

  final response = await supabase
      .from('items')
      .select()
      .eq('user_id', user.id)
      .order('updated_at', ascending: false)
      .range(newPage * 4, newPage * 4 + 3); // always 4 items

  setState(() {
    items = List.from(response);
    page = newPage;
  });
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



  Future<void> CreateItem() async {


    final user = supabase.auth.currentUser;

   if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User not logged in")),
      );
      return;
    }

    try {

      

    // ✅ Upload image FIRST (if exists)
    if (_imageFile != null || _webImageBytes != null) {
      final fileName =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';

      final publicUrl = supabase.storage.from('blog-images').getPublicUrl(fileName);
      setState(() {
        _imageUrl = publicUrl;
      });

      if (kIsWeb && _webImageBytes != null) {
        await supabase.storage
            .from('blog-images')
            .uploadBinary(fileName, _webImageBytes!);
      } else if (_imageFile != null) {
        await supabase.storage
            .from('blog-images')
            .upload(fileName, _imageFile!);
      }

      _imageUrl =
          supabase.storage.from('blog-images').getPublicUrl(fileName);
    }


      await supabase.from('items').insert({
        'title':  titleController.text,
        'content': contentController.text,
        'image_url': _imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
        'user_id': user.id,

        'display_name': nameController.text, 
        'dpimage_url': _DpImageUrl,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Item created successfully")),
      );

      setState(() {
        titleController.clear();
        contentController.clear();
        _imageFile = null;
        _webImageBytes = null;
        _imageUrl = null;
      });

    } catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to create item: $e")),
      );

    }
    await fetchItems(0);

  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
    Navigator.pop(context);

  }

  Future<void> deleteItem(dynamic id) async {
  final user = supabase.auth.currentUser;

  try {
    final response = await supabase
        .from('items')
        .delete()
        .eq('id', id)
        .eq('user_id', user!.id)
        .select();

    if (response.isEmpty) {
      throw Exception("Delete blocked (RLS or wrong user)");
    }

    // ✅ REMOVE ONLY THE DELETED ITEM (NO REFETCH)
    setState(() {
      items.removeWhere((item) => item['id'] == id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Deleted successfully")),
    );

    // ✅ OPTIONAL: refill if less than 4 items
    if (items.length < 4) {
      fetchItems(page);
    }

  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Delete failed: $e")),
    );
  }
}
  
  @override
Widget build(BuildContext context) {

  final user = supabase.auth.currentUser;
  return Scaffold(

    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (items.isNotEmpty && items[0]['dpimage_url'] != null)
              CircleAvatar(
                radius: 20,
                backgroundImage: NetworkImage(items[0]['dpimage_url']),
              )
            else
              const CircleAvatar(
                radius: 20,
                child: Icon(Icons.person),
              ),

            const SizedBox(width: 10),

            Text(
              items.isNotEmpty ? (items[0]['display_name'] ?? "User") : "User",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const Spacer(),

            ElevatedButton(
              onPressed: signOut,
              child: const Text("Sign Out"),
            ),
          ],
        ),

        const SizedBox(height: 10),


      

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Post a new blog", 
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)
              ),
              
            ],
          ),

          // 🔹 TOP INPUT SECTION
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
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(vertical: 50, horizontal: 12),
              labelText: "Content",
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              ElevatedButton(
                onPressed: CreateItem,
                child: const Text("Create"),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: pickImage,
                child: const Text("Upload Image For Your Blog (optional)"),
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
          const SizedBox(height: 20),

          // 🔹 GRID SECTION (2x2)
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text("No blogs yet."))
            
            
            :GridView.builder(
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 80,
                mainAxisSpacing: 40,
                childAspectRatio: 2.0,
              ),
              itemBuilder: (context, index) {
                final item = items[index];

                return Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Text(item['title'] ?? '', maxLines: 1),
                      Text(item['content'] ?? '', maxLines: 2),

                      const SizedBox(height: 6),

                      if (item['image_url'] != null)
                        SizedBox(
                        height: 350, // 👈 control size here
                        width: 900,
                        child: Image.network(
                          item['image_url'],
                          fit: BoxFit.contain,
                        ),
                      )
                      else
                        const SizedBox(
                      height: 350,
                      child: Center(child: Text("No Image")),
                    ),

                      const SizedBox(height: 6),

                      // 🔽 BUTTONS
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ViewPage(item: item),
                                ),
                              );
                            },
                            child: const Text("VIEW"),
                          ),
                          
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EditPage(item: item),
                                ),
                              ).then((updatedItem) async {
                              await fetchItems(0);

                              if (updatedItem != null) {
                                setState(() {
                                  items.removeWhere((i) => i['id'] == updatedItem['id']);
                                  items.insert(0, updatedItem); // 👈 FORCE TO GRID 1
                                });
                              }
                            }); // refresh after edit
                                },
                            child: const Text("EDIT"),
                          ),
                          ElevatedButton(
                            onPressed: () => deleteItem(item['id']),
                            child: const Text("DELETE"),
                          ),
                        ],
                      )
                    ],
                  ),
                );
              },
            ),
          ),

          // 🔹 PAGINATION (SIMPLE)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: page > 0 ? () => fetchItems(page - 1) : null,
                child: const Text("<"),
              ),
              const SizedBox(width: 10),
              Text("Page ${page + 1}"),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => fetchItems(page + 1),
                child: const Text(">"),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
  }
