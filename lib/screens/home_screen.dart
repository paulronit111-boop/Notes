
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'semester_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void openSemester(
    BuildContext context,
    String university,
    int semester,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SemesterScreen(
          university: university,
          semester: semester,
        ),
      ),
    );
  }

  Widget universitySection(
    BuildContext context, {
    required String university,
    required List<int> semesters,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE9EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: background,
                child: Icon(Icons.account_balance, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  university,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: semesters.length,
            gridDelegate:
                const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 190,
              mainAxisExtent: 95,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final semester = semesters[index];

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => openSemester(
                  context,
                  university,
                  semester,
                ),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.folder_rounded,
                        color: color,
                        size: 25,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '$semester${semester == 1 ? "st" : semester == 2 ? "nd" : semester == 3 ? "rd" : "th"} Semester',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'University Notes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF3157C8),
                        Color(0xFF6485E8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        color: Colors.white,
                        size: 35,
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Your Notes Library',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Select a university and semester to manage your notes.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Select University',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                universitySection(
                  context,
                  university: 'Assam University',
                  semesters: [5, 6, 7, 8],
                  color: const Color(0xFF3157C8),
                  background: const Color(0xFFEAF0FF),
                ),
                const SizedBox(height: 20),
                universitySection(
                  context,
                  university: 'Gurucharan University',
                  semesters: [1, 2, 3, 4, 5, 6, 7, 8],
                  color: const Color(0xFF16845B),
                  background: const Color(0xFFE7F6EF),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
