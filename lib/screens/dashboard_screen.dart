import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'edit_book_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List books = [];
  List filteredBooks = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadBooks();
  }

  int getCrossAxisCount(double width) {
    if (width >= 1200) return 4;
    if (width >= 900) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  Future<void> loadBooks() async {
    final snapshot = await FirebaseFirestore.instance.collection("books").get();

    books = snapshot.docs.map((doc) {
      var data = doc.data();
      data["id"] = doc.id;
      return data;
    }).toList();

    filteredBooks = books;

    setState(() {
      loading = false;
    });
  }

  Future<void> deleteBook(int index) async {
    await FirebaseFirestore.instance
        .collection("books")
        .doc(books[index]["id"])
        .delete();

    loadBooks();
  }

  Future<void> toggleIssue(int index) async {
    bool newStatus = !books[index]["issued"];

    await FirebaseFirestore.instance
        .collection("books")
        .doc(books[index]["id"])
        .update({"issued": newStatus});

    loadBooks();
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacementNamed(context, "/login");
  }

  void searchBook(String value) {
    setState(() {
      filteredBooks = books.where((book) {
        return book["title"].toString().toLowerCase().contains(
          value.toLowerCase(),
        );
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text("📚 Library Dashboard"),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: logout),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.pushNamed(context, "/addBook");
          loadBooks();
        },
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: EdgeInsets.all(width < 600 ? 10 : 20),
              child: GridView.builder(
                itemCount: filteredBooks.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: getCrossAxisCount(width),
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: width < 600 ? 1.6 : 1.8, // 🔥 FIXED
                ),
                itemBuilder: (context, i) {
                  final b = filteredBooks[i];

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.shade300,
                          blurRadius: 5,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b["title"],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const SizedBox(height: 6),

                        // ✅ FLEXIBLE CONTENT (FIX)
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Author: ${b["author"] ?? ""}"),
                                Text("ISBN: ${b["isbn"] ?? ""}"),
                                Text("Quantity: ${b["quantity"] ?? ""}"),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 6),

                        Wrap(
                          spacing: 5,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: b["issued"]
                                    ? Colors.red.shade100
                                    : Colors.green.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                b["issued"] ? "Issued" : "Available",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: b["issued"]
                                      ? Colors.red
                                      : Colors.green,
                                ),
                              ),
                            ),

                            IconButton(
                              icon: const Icon(Icons.swap_horiz),
                              onPressed: () => toggleIssue(i),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () async {
                                final updated = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditBookScreen(book: b),
                                  ),
                                );
                                if (updated != null) loadBooks();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => deleteBook(i),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
