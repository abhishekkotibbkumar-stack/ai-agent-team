import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const AIAgentTeamApp());
}

class AIAgentTeamApp extends StatelessWidget {
  const AIAgentTeamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Agent Team',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD0BCFF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const MainDashboard(),
    );
  }
}

class AgentInfo {
  final String name;
  final String role;
  final String description;
  final IconData icon;
  final String status;

  AgentInfo({
    required this.name,
    required this.role,
    required this.description,
    required this.icon,
    required this.status,
  });
}

class ChatMessage {
  final String sender;
  final String text;
  final bool isUser;
  final String? agentRole;
  final DateTime timestamp;

  ChatMessage({
    required this.sender,
    required this.text,
    required this.isUser,
    this.agentRole,
    required this.timestamp,
  });
}

class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _currentIndex = 0;
  String _backendUrl = "http://10.0.2.2:8000"; // Default for Android Emulator

  final List<AgentInfo> _agents = [
    AgentInfo(
      name: "Team Leader",
      role: "team_leader",
      description: "Coordinates research, coding, design, and testing agents.",
      icon: Icons.supervisor_account,
      status: "Active",
    ),
    AgentInfo(
      name: "Researcher",
      role: "researcher",
      description: "Fact checking, research, and technical analysis.",
      icon: Icons.search,
      status: "Ready",
    ),
    AgentInfo(
      name: "Coder",
      role: "coding_agent",
      description: "App development, coding, and bug fixing.",
      icon: Icons.code,
      status: "Ready",
    ),
    AgentInfo(
      name: "Designer",
      role: "ui_designer",
      description: "UI/UX design, layouts, and Material 3 systems.",
      icon: Icons.palette,
      status: "Ready",
    ),
    AgentInfo(
      name: "Tester",
      role: "qa_tester",
      description: "Testing, quality assurance, and test coverage.",
      icon: Icons.bug_report,
      status: "Ready",
    ),
  ];

  final List<ChatMessage> _messages = [];
  String _selectedAgentRole = "team_leader";
  bool _isLoading = false;
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _urlController.text = _backendUrl;
    _messages.add(
      ChatMessage(
        sender: "Team Leader",
        text: "Namaste! I am your Team Leader. Select an agent, type your task below, and let our AI team build it for you!",
        isUser: false,
        agentRole: "team_leader",
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(
        ChatMessage(
          sender: "You",
          text: text,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );
      _promptController.clear();
      _isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse("$_backendUrl/chat"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "prompt": text,
          "agent_role": _selectedAgentRole,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiResponse = data["response"] ?? "No response received.";
        final agentName = _agents.firstWhere(
          (a) => a.role == _selectedAgentRole,
          orElse: () => _agents[0],
        ).name;

        setState(() {
          _messages.add(
            ChatMessage(
              sender: agentName,
              text: aiResponse,
              isUser: false,
              agentRole: _selectedAgentRole,
              timestamp: DateTime.now(),
            ),
          );
        });
      } else {
        final errorData = jsonDecode(response.body);
        final errorMsg = errorData["detail"] ?? "Server error: ${response.statusCode}";
        setState(() {
          _messages.add(
            ChatMessage(
              sender: "System Error",
              text: errorMsg,
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(
          ChatMessage(
            sender: "Connection Error",
            text: "Failed to connect to backend at $_backendUrl.\nDetails: $e",
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildChatTab(),
      _buildAgentsTab(),
      _buildSettingsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0
            ? 'AI Agent Chat'
            : _currentIndex == 1
                ? 'Agent Team Dashboard'
                : 'Settings'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            selectedIcon: Icon(Icons.group),
            label: 'Agents',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildChatTab() {
    return Column(
      children: [
        // Agent Selector Header
        Container(
          padding: const EdgeInsets.all(12),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Row(
            children: [
              const Text("Target Agent: ", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<String>(
                  value: _selectedAgentRole,
                  isExpanded: true,
                  items: _agents.map((agent) {
                    return DropdownMenuItem<String>(
                      value: agent.role,
                      child: Text("${agent.name} (${agent.role})"),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedAgentRole = val;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        // Chat Messages List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              return Align(
                alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  decoration: BoxDecoration(
                    color: msg.isUser
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.sender,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: msg.isUser
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        msg.text,
                        style: TextStyle(
                          color: msg.isUser
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: LinearProgressIndicator(),
          ),
        // Input Bar
        Container(
          padding: const EdgeInsets.all(8),
          color: Theme.of(context).colorScheme.surface,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promptController,
                  decoration: const InputDecoration(
                    hintText: 'Ask the AI agent team a task...',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _isLoading ? null : _sendMessage,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAgentsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _agents.length,
      itemBuilder: (context, index) {
        final agent = _agents[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(agent.icon, color: Theme.of(context).colorScheme.onPrimaryContainer),
            ),
            title: Text(agent.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(agent.description),
                const SizedBox(height: 6),
                Chip(
                  label: Text(agent.status),
                  backgroundColor: agent.status == "Active" ? Colors.green.shade100 : Colors.blue.shade50,
                  labelStyle: TextStyle(fontSize: 10, color: agent.status == "Active" ? Colors.green.shade800 : Colors.blue.shade800),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  Widget _buildSettingsTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Backend Configuration',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Set your FastAPI backend URL (e.g. http://10.0.2.2:8000 for Android emulator or your Hugging Face Space URL).',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _urlController,
            decoration: const InputDecoration(
              labelText: 'Backend Base URL',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              setState(() {
                _backendUrl = _urlController.text.trim();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Backend URL updated successfully!')),
              );
            },
            icon: const Icon(Icons.save),
            label: const Text('Save URL'),
          ),
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Security Notice',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.redAccent),
          ),
          const SizedBox(height: 8),
          const Text(
            'Gemini API keys are kept securely on the FastAPI backend only. No API keys or secrets are ever stored or exposed in the Flutter application.',
            style: TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
