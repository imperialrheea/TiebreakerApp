import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() => runApp(const TiebreakerApp());

class TiebreakerApp extends StatelessWidget {
  const TiebreakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tiebreaker AI',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Georgia',
      ),
      home: const TiebreakerHomePage(),
    );
  }
}

class TiebreakerHomePage extends StatefulWidget {
  const TiebreakerHomePage({super.key});

  @override
  State<TiebreakerHomePage> createState() => _TiebreakerHomePageState();
}

class _TiebreakerHomePageState extends State<TiebreakerHomePage> with SingleTickerProviderStateMixin {
  final TextEditingController _scenarioController = TextEditingController();
  late TabController _tabController;

  String _generatedScenario = "";
  Map<String, dynamic> _swotAnalysis = {
    "Strengths": [],
    "Weaknesses": [],
    "Opportunities": [],
    "Threats": [],
  };

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Future<void> _generateAnalysis() async {
    final input = _scenarioController.text.trim();
    if (input.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final response = await fetchAIAnalysis(input);
      setState(() {
        _generatedScenario = response['summary'] ?? "";
        _swotAnalysis = response['swot'] ?? _swotAnalysis;
        _isLoading = false;
        _tabController.animateTo(0); // Auto switch to Analysis tab
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}")),
      );
    }
  }

  Future<Map<String, dynamic>> fetchAIAnalysis(String input) async {
    const apiKey = '';
    // Fixed URL to version 1.5-flash
    final url = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "contents": [{"parts": [{"text": "Analyze this decision: '$input'. Return ONLY a JSON object: {\"summary\": \"...\", \"swot\": {\"Strengths\": [], \"Weaknesses\": [], \"Opportunities\": [], \"Threats\": []}}"}]}],
        "generationConfig": {"response_mime_type": "application/json"}
      }),
    );

    if (response.statusCode == 200) {
      final decodedData = jsonDecode(response.body);
      final textResponse = decodedData['candidates'][0]['content']['parts'][0]['text'];
      // Sometimes Gemini returns text wrapped in ```json ... ```
      final cleanJson = textResponse.replaceAll('```json', '').replaceAll('```', '').trim();
      return jsonDecode(cleanJson);
    } else {
      final errorData = jsonDecode(response.body);
      throw Exception('Gemini Error: ${errorData['error']?['message'] ?? response.statusCode}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("TIEBREAKER AI", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 2)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.deepPurple.shade900, Colors.black],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildInputCard(),
              ),

              if (_isLoading)
                const Expanded(child: Center(child: CircularProgressIndicator(color: Colors.amberAccent))),

              if (_generatedScenario.isNotEmpty && !_isLoading) ...[
                const SizedBox(height: 10),
                TabBar(
                  controller: _tabController,
                  indicatorColor: Colors.amberAccent,
                  labelColor: Colors.amberAccent,
                  unselectedLabelColor: Colors.white38,
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: "ANALYSIS"),
                    Tab(text: "SUMMARY"),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSwotGrid(),
                      _buildSummaryView(),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwotGrid() {
    return GridView.count(
      padding: const EdgeInsets.all(20),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6, // INCREASED: Boxes are now much shorter
      children: [
        _buildSwotTile("STRENGTHS", _swotAnalysis["Strengths"], Colors.greenAccent, Icons.add_circle),
        _buildSwotTile("WEAKNESSES", _swotAnalysis["Weaknesses"], Colors.pinkAccent, Icons.remove_circle),
        _buildSwotTile("OPPORTUNITIES", _swotAnalysis["Opportunities"], Colors.lightBlueAccent, Icons.explore),
        _buildSwotTile("THREATS", _swotAnalysis["Threats"], Colors.orangeAccent, Icons.warning_amber),
      ],
    );
  }

  Widget _buildSwotTile(String title, List<dynamic> items, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 12),
              const SizedBox(width: 4),
              Text(title, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
            ],
          ),
          const Divider(height: 8, color: Colors.white10),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  items.join(", "),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18, // INCREASED: Text is now very large
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.blueAccent, size: 30),
          const SizedBox(height: 15),
          Text(
            _generatedScenario,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          TextField(
            controller: _scenarioController,
            maxLines: 2,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: const InputDecoration(
              hintText: "Enter your dilemma here...",
              hintStyle: TextStyle(color: Colors.white24),
              border: InputBorder.none,
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _generateAnalysis,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 40),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("ANALYZE NOW", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
