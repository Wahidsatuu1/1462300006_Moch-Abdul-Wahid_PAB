import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'detail_page.dart';
import 'register_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  
  List<Widget> get _pages => [
    const DashboardTab(),
    FavoriteTab(onBack: () => setState(() => _currentIndex = 0)),
    const NotificationTab(),
    const ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.black87,
        unselectedItemColor: Colors.grey,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home, color: _currentIndex == 0 ? Colors.blue : Colors.grey), 
            label: 'Home'
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite, color: _currentIndex == 1 ? Colors.pink : Colors.grey), 
            label: 'Favorite'
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications, color: _currentIndex == 2 ? Colors.orange : Colors.grey), 
            label: 'Notification'
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person, color: _currentIndex == 3 ? Colors.teal : Colors.grey), 
            label: 'Profile'
          ),
        ],
      ),
    );
  }
}

// ----------------- DASHBOARD TAB -----------------
class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  List<dynamic> _newsList = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _offset = 0;
  final int _limit = 20;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchNews();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200 &&
          !_isLoadingMore &&
          _hasMore) {
        _loadMoreNews();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchNews() async {
    setState(() {
      _isLoading = true;
      _offset = 0;
      _hasMore = true;
    });
    try {
      final response = await http.get(
        Uri.parse('https://api.spaceflightnewsapi.net/v4/articles/?limit=$_limit&offset=$_offset')
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List results = data['results'];
        // Pindahkan berita dari sumber yang aman (SpaceNews, NASA) ke paling atas
        List safeSites = ['SpaceNews', 'NASA'];
        results.sort((a, b) {
          bool aSafe = safeSites.contains(a['news_site']);
          bool bSafe = safeSites.contains(b['news_site']);
          if (aSafe && !bSafe) return -1;
          if (!aSafe && bSafe) return 1;
          return 0;
        });

        setState(() {
          _newsList = results;
          _isLoading = false;
          if (data['next'] == null) {
            _hasMore = false;
          }
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreNews() async {
    setState(() {
      _isLoadingMore = true;
      _offset += _limit;
    });
    try {
      final response = await http.get(
        Uri.parse('https://api.spaceflightnewsapi.net/v4/articles/?limit=$_limit&offset=$_offset')
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List newResults = data['results'];
        
        setState(() {
          _newsList.addAll(newResults);
          // Pindahkan berita dari sumber yang aman (SpaceNews, NASA) ke paling atas
          List safeSites = ['SpaceNews', 'NASA'];
          _newsList.sort((a, b) {
            bool aSafe = safeSites.contains(a['news_site']);
            bool bSafe = safeSites.contains(b['news_site']);
            if (aSafe && !bSafe) return -1;
            if (!aSafe && bSafe) return 1;
            return 0;
          });
          
          _isLoadingMore = false;
          if (data['next'] == null) {
            _hasMore = false;
          }
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      appBar: AppBar(title: const Text('SpaceNews Dashboard')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _fetchNews,
            child: ListView.builder(
              controller: _scrollController,
              itemCount: _newsList.length + (_isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _newsList.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final news = _newsList[index];
                if (index == 0) {
                  return InkWell(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (context) => DetailPage(article: news)
                      ));
                    },
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0,2))],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Image.network(
                            news['image_url'] ?? '',
                            height: 250,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Container(
                              height: 250, 
                              width: double.infinity,
                              color: Colors.grey[300],
                              child: const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
                            ),
                          ),
                          Positioned(
                            bottom: 0, left: 0, right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.black87, Colors.transparent],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                )
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
                                    child: const Text('HEADLINE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    news['title'] ?? 'No Title',
                                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  );
                }

                return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (context) => DetailPage(article: news)
                    ));
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.network(
                        news['image_url'] ?? '',
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(
                          height: 200, 
                          width: double.infinity,
                          color: Colors.grey[300],
                          child: const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              news['title'] ?? 'No Title',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              news['news_site'] ?? 'Unknown',
                              style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          ),
        ),
    );
  }
}

// ----------------- FAVORITE TAB -----------------
class FavoriteTab extends StatelessWidget {
  final VoidCallback? onBack;
  const FavoriteTab({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: Colors.indigo.shade50,
        appBar: AppBar(
          title: const Text('Favorites'),
          leading: onBack != null ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack) : null,
        ),
        body: const Center(child: Text("Please login to see favorites")),
      );
    }

    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      appBar: AppBar(
        title: const Text('Favorites'),
        leading: onBack != null ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack) : null,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('favorites')
            .where('userId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No favorite articles yet."));
          }
          final favorites = snapshot.data!.docs;
          return ListView.builder(
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final doc = favorites[index];
              final data = doc.data() as Map<String, dynamic>;
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    final articleMap = {
                      'id': data['articleId'],
                      'title': data['title'],
                      'image_url': data['image_url'],
                      'summary': data['summary'],
                      'news_site': data['news_site'],
                    };
                    Navigator.push(context, MaterialPageRoute(builder: (context) => DetailPage(article: articleMap)));
                  },
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(8),
                    leading: data['image_url'] != null && data['image_url'].toString().isNotEmpty
                        ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            data['image_url'],
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Container(width: 80, height: 80, color: Colors.grey[300], child: const Icon(Icons.broken_image)),
                          ),
                        )
                      : Container(width: 80, height: 80, color: Colors.grey[300], child: const Icon(Icons.image_not_supported)),
                  title: Text(data['title'] ?? 'No Title', style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.favorite, color: Colors.red),
                ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ----------------- NOTIFICATION TAB -----------------
class NotificationTab extends StatelessWidget {
  const NotificationTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        children: const [
          ListTile(
            leading: Icon(Icons.notifications_active),
            title: Text('Welcome to SpaceNews Core!'),
            subtitle: Text('Enjoy reading the latest space flight news.'),
          ),
          ListTile(
            leading: Icon(Icons.notifications),
            title: Text('New update available'),
            subtitle: Text('Check out the new features in the dashboard.'),
          ),
        ],
      ),
    );
  }
}

// ----------------- PROFILE TAB -----------------
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('isLoggedIn');
    
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const RegisterScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: Colors.indigo.shade50,
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: Text("Not logged in.")),
      );
    }

    return Scaffold(
      backgroundColor: Colors.indigo.shade50,
      appBar: AppBar(title: const Text('Profile')),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Auto-repair missing Firestore data (because of earlier error)
          if (snapshot.hasData && !snapshot.data!.exists) {
            FirebaseFirestore.instance.collection('users').doc(user.uid).set({
              'name': 'Moch Abdul Wahid',
              'email': user.email ?? 'mochabdulwahid679@gmail.com',
              'instagram': 'Wahidsatuu1',
            });
          }

          String name = "Moch Abdul Wahid";
          String instagram = "Wahidsatuu1";
          
          if (snapshot.hasData && snapshot.data!.data() != null) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            name = data['name'] ?? name;
            instagram = data['instagram'] != null && data['instagram'].toString().isNotEmpty 
                ? data['instagram'] 
                : instagram;
          }

          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircleAvatar(
                  radius: 60,
                  backgroundImage: AssetImage('assets/images/profile.jpg'),
                  backgroundColor: Colors.transparent,
                ),
                const SizedBox(height: 20),
                Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text(user.email ?? '', style: const TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 10),
                Text('IG: @$instagram', style: const TextStyle(fontSize: 16, color: Colors.blueAccent)),
                const SizedBox(height: 40),
                ElevatedButton.icon(
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
