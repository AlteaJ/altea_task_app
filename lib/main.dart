import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart'; 
import 'todo_service.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Teacher Task App',
      theme: ThemeData(
        // 1. CHANGED: New primary color scheme
        primarySwatch: Colors.teal,
        scaffoldBackgroundColor: Colors.blueGrey[50], 
      ),
      home: const TaskScreen(),
    );
  }
}

class TaskScreen extends StatefulWidget {
  const TaskScreen({super.key});

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  int _selectedIndex = 1;
  final TodoService _todoService = TodoService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 2. CHANGED: A solid, colored App Bar instead of transparent
      appBar: AppBar(
        backgroundColor: Colors.teal,
        elevation: 4,
        leading: const Icon(Icons.menu, color: Colors.white), 
        title: const Text('Classroom Hub', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.logout, color: Colors.white),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // Aligns text to the left
          children: [
            // 3. CHANGED: Simpler header, Add button removed from here
            const Text('My Schedule', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.teal)),
            const SizedBox(height: 20),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _todoService.getTasks(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Text('Error loading tasks'));
                  }

                  final tasks = snapshot.data!.docs;

                  if (tasks.isEmpty) {
                    return const Center(child: Text('Your schedule is clear!'));
                  }

                  return ListView.builder(
                    itemCount: tasks.length,
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      final data = task.data() as Map<String, dynamic>;
                      final docId = task.id;

                      Color statusColor = Colors.orange;
                      if (data['status'] == 'Completed') statusColor = Colors.green;
                      if (data['status'] == 'Incomplete') statusColor = Colors.redAccent;

                      return _buildTaskCard(
                        data['title'] ?? '',
                        data['subtitle'] ?? '',
                        data['status'] ?? 'In Progress',
                        statusColor,
                        docId,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      
      // 4. CHANGED: Added a classic Floating Action Button for adding tasks
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddTaskDialog(context),
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Task', style: TextStyle(color: Colors.white)),
      ),

      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.teal, // Match new theme
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.check_circle), label: 'Tasks'),
          BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Grades'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  // 5. CHANGED: Task cards now have subtle borders instead of heavy shadows
  Widget _buildTaskCard(String title, String subtitle, String status, Color statusColor, String docId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300), // Subtle border
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), // Larger font
                Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 14)), // Removed the pill shape
              ],
            ),
            const SizedBox(height: 6),
            Text(subtitle, style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red), // Different delete icon
                onPressed: () => _todoService.deleteTask(docId), 
              ),
            )
          ],
        ),
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    final TextEditingController titleController = TextEditingController();
    final TextEditingController subtitleController = TextEditingController();
    String selectedStatus = 'In Progress';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), // Rounded dialog
              title: const Text('Add to Schedule', style: TextStyle(color: Colors.teal)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Task Title')),
                  TextField(controller: subtitleController, decoration: const InputDecoration(labelText: 'Subtitle')),
                  const SizedBox(height: 10),
                  DropdownButton<String>(
                    value: selectedStatus,
                    isExpanded: true,
                    items: ['In Progress', 'Completed', 'Incomplete'].map((String value) {
                      return DropdownMenuItem<String>(value: value, child: Text(value));
                    }).toList(),
                    onChanged: (newValue) => setState(() => selectedStatus = newValue!),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                  onPressed: () {
                    if (titleController.text.isNotEmpty) {
                      _todoService.addTask(titleController.text, subtitleController.text, selectedStatus);
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Save', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          }
        );
      },
    );
  }
}