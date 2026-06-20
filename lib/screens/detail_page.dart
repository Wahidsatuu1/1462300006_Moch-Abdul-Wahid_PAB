import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DetailPage extends StatefulWidget {
  final Map<String, dynamic> article;
  const DetailPage({super.key, required this.article});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  bool _isFavorite = false;
  String _docId = '';

  @override
  void initState() {
    super.initState();
    _checkFavorite();
  }

  void _checkFavorite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final articleId = widget.article['id'].toString();
      final query = await FirebaseFirestore.instance
          .collection('favorites')
          .where('userId', isEqualTo: user.uid)
          .where('articleId', isEqualTo: articleId)
          .get();
      
      if (query.docs.isNotEmpty) {
        setState(() {
          _isFavorite = true;
          _docId = query.docs.first.id;
        });
      }
    }
  }

  void _toggleFavorite() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_isFavorite) {
      // Remove from favorites
      await FirebaseFirestore.instance.collection('favorites').doc(_docId).delete();
      setState(() {
        _isFavorite = false;
        _docId = '';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Removed from favorites')));
      }
    } else {
      // Add to favorites
      final docRef = await FirebaseFirestore.instance.collection('favorites').add({
        'userId': user.uid,
        'articleId': widget.article['id'].toString(),
        'title': widget.article['title'],
        'image_url': widget.article['image_url'] ?? '',
        'summary': widget.article['summary'] ?? '',
        'news_site': widget.article['news_site'] ?? '',
        'timestamp': FieldValue.serverTimestamp(),
      });
      setState(() {
        _isFavorite = true;
        _docId = docRef.id;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to favorites')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Article'),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.red : Colors.white,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(
              widget.article['image_url'] ?? '',
              width: double.infinity,
              height: 250,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => Container(
                  height: 250, 
                  width: double.infinity,
                  color: Colors.grey[300],
                  child: const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey))
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.article['title'] ?? 'No Title',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Published by: ${widget.article['news_site']}',
                    style: const TextStyle(fontSize: 16, color: Colors.indigo, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Summary',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.article['summary'] ?? 'No summary available.',
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
