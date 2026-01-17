import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const GitHubExplorerApp());
}

class GitHubExplorerApp extends StatelessWidget {
  const GitHubExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GitHub Explorer',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const UserSearchPage(),
    );
  }
}

/* ================= USER SEARCH PAGE ================= */

class UserSearchPage extends StatefulWidget {
  const UserSearchPage({super.key});

  @override
  State<UserSearchPage> createState() => _UserSearchPageState();
}

class _UserSearchPageState extends State<UserSearchPage> {
  final TextEditingController controller = TextEditingController();
  List users = [];
  bool isLoading = false;

  Future<void> searchUsers(String query) async {
    if (query.isEmpty) return;

    setState(() {
      isLoading = true;
      users.clear();
    });

    final response = await http.get(
      Uri.parse('https://api.github.com/search/users?q=$query'),
    );

    if (!mounted) return;

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        users = data['items'];
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to fetch users')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GitHub Explorer')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: controller,
              onSubmitted: searchUsers,
              decoration: InputDecoration(
                hintText: 'Search GitHub username...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => searchUsers(controller.text),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 10),
            isLoading
                ? const CircularProgressIndicator()
                : Expanded(
                    child: ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundImage: NetworkImage(user['avatar_url']),
                                 ),
                            title: Text(
                                  user['login'],
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                     onTap: () {
                                         Navigator.push(
                                               context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                UserDetailPage(username: user['login']),
                                   ),
                                 );
                           },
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

/* ================= USER DETAIL PAGE ================= */

class UserDetailPage extends StatefulWidget {
  final String username;

  const UserDetailPage({super.key, required this.username});

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  Map user = {};
  List repos = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    final userRes = await http.get(
      Uri.parse('https://api.github.com/users/${widget.username}'),
    );

    final repoRes = await http.get(
      Uri.parse('https://api.github.com/users/${widget.username}/repos'),
    );

    if (!mounted) return;

    if (userRes.statusCode == 200 && repoRes.statusCode == 200) {
      setState(() {
        user = json.decode(userRes.body);
        repos = json.decode(repoRes.body);
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.username)),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: NetworkImage(user['avatar_url']),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    user['name'] ?? user['login'],
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  Text(user['bio'] ?? 'No bio'),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text('Repos: ${user['public_repos']}'),
                      Text('Followers: ${user['followers']}'),
                      Text('Following: ${user['following']}'),
                    ],
                  ),
                  const Divider(height: 30),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Repositories',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: repos.length,
                    itemBuilder: (context, index) {
                      final repo = repos[index];
                      return Card(
                        child: ListTile(
                          title: Text(repo['name']),
                          subtitle: Text(
                            repo['description'] ?? 'No description',
                          ),
                          trailing:
                              Text('⭐ ${repo['stargazers_count']}'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}