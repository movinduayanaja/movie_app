
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constant.dart';
import 'package:flutter_movie_app/widgets/movie_list.dart';
import 'package:http/http.dart' as http;

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState(); // ✅ correct method name
}

class _HomepageState extends State<Homepage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool _isSearching = false;
  bool _isLoading = false;

  // Keep search results as Map<String, dynamic> to avoid Model coupling
  List<Map<String, dynamic>> _searchResults = [];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _performSearch(value);
    });
  }

  Future<void> _performSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _isLoading = true;
    });

    try {
      final url = Uri.parse(
        "${AppConstants.baseUrl}search/movie"
        "?api_key=${AppConstants.apiKey}"
        "&query=${Uri.encodeQueryComponent(trimmed)}",
      );

      final resp = await http.get(url);

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final List results = (data is Map && data['results'] is List) ? data['results'] : <dynamic>[];

        final normalized = results.map<Map<String, dynamic>>((item) {
          final map = (item is Map) ? item : <String, dynamic>{};
          return {
            'id': map['id'],
            'title': (map['title'] ?? map['name'] ?? 'Untitled') as String,
            'poster_path': map['poster_path'],
            'backdrop_path': map['backdrop_path'],
            'release_date': map['release_date'],
            'vote_average': map['vote_average'],
            'overview': map['overview'],
          };
        }).toList();

        setState(() {
          _searchResults = normalized;
        });
      } else {
        setState(() {
          _searchResults = [];
        });
      }
    } catch (_) {
      setState(() {
        _searchResults = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: SizedBox.expand(
        child: Stack(
          children: [
            // Background layers
            Positioned.fill(
              child: Container(
                color: Colors.black,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
            Positioned(child: Image.asset('assets/bg1.png')),
            Positioned( // ✅ not const; ensure asset path exists in pubspec.yaml
              top: 250, right: -150,
              child: Image.asset('assets/bg2.png'),
            ),
            Positioned.fill(
              child: Container(color: Colors.black.withOpacity(0.3)),
            ),

            // Content
            Center(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: size.height * 0.1),
                    const Center(
                      child: Text(
                        'What would you \n like to watch?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 35,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    SizedBox(height: size.height * 0.03),

                    // Search bar
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.white38,
                                hintText: 'Search...',
                                prefixIcon: const Icon(Icons.search),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 20),
                          GestureDetector(
                            onTap: () => _performSearch(_searchController.text),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white38,
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: const Icon(Icons.search, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Search results section
                    if (_isSearching) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: Colors.white70),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Results for: "${_searchController.text.trim()}"',
                                style: const TextStyle(color: Colors.white70),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_isLoading)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            if (!_isLoading)
                              TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _isSearching = false;
                                    _searchResults = [];
                                  });
                                },
                                child: const Text('Clear'),
                              ),
                          ],
                        ),
                      ),

                      if (!_isLoading && _searchResults.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                          child: Text(
                            'No movies found.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),

                      if (_searchResults.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: ListView.separated(
                            physics: const NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                            itemCount: _searchResults.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final movie = _searchResults[index];

                              final posterPath = movie['poster_path'] as String?;
                              final posterUrl = (posterPath != null && posterPath.isNotEmpty)
                                  ? "${AppConstants.baseImageUrl}$posterPath" // ✅ correct constant name
                                  : null;

                              final title = (movie['title'] as String?) ?? 'Untitled';
                              final releaseDate = (movie['release_date'] as String?) ?? '';
                              final rating = movie['vote_average'];

                              return Container(
                                decoration: BoxDecoration(
                                  color: Colors.white10,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(8),
                                  leading: posterUrl != null
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            posterUrl,
                                            width: 60,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(Icons.movie, color: Colors.white54),
                                          ),
                                        )
                                      : const Icon(Icons.movie, color: Colors.white54, size: 40),
                                  title: Text(
                                    title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    [
                                      if (releaseDate.isNotEmpty) releaseDate,
                                      if (rating != null) '⭐ ${rating.toString()}',
                                    ].join('   '),
                                    style: const TextStyle(color: Colors.white70),
                                  ),
                                  // Navigate to detail page on tap
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => _SearchDetailPage(movie: movie),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),

                      const SizedBox(height: 16),
                    ],

                    // Original sections (only when not searching)
                    if (!_isSearching) ...[
                      const MovieList(type: 'popular', title: 'Popular'),
                      const MovieList(type: 'top_rated', title: 'Top Rated'),
                      const MovieList(type: 'upcoming', title: 'Upcomming'),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchDetailPage extends StatelessWidget {
  final Map<String, dynamic> movie;
  const _SearchDetailPage({required this.movie});

  @override
  Widget build(BuildContext context) {
    final title = (movie['title'] as String?) ?? 'Untitled';
    final overview = (movie['overview'] as String?) ?? 'No overview available.';
    final releaseDate = (movie['release_date'] as String?) ?? '';
    final rating = movie['vote_average'];
    final posterPath = movie['poster_path'] as String?;
    final backdropPath = movie['backdrop_path'] as String?;

    final posterUrl = (posterPath != null && posterPath.isNotEmpty)
        ? "${AppConstants.baseImageUrl}$posterPath" // ✅ consistent
        : null;

    final backdropUrl = (backdropPath != null && backdropPath.isNotEmpty)
        ? "${AppConstants.baseImageUrl}$backdropPath"
        : null;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (backdropUrl != null)
              Image.network(
                backdropUrl,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (posterUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        posterUrl,
                        width: 120,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.movie, color: Colors.white54, size: 48),
                      ),
                    )
                  else
                    const Icon(Icons.movie, color: Colors.white54, size: 48),

                  const SizedBox(width: 16),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (releaseDate.isNotEmpty)
                              Text(
                                'Release: $releaseDate',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            if (rating != null) ...[
                              const SizedBox(width: 12),
                              Text(
                                '⭐ ${rating.toString()}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                overview,
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}