import 'package:flutter/material.dart';
import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/services/auth_service.dart';
import 'package:rozgar_connect/services/user_service.dart';
import 'package:rozgar_connect/utils/skills_list.dart';
import 'package:rozgar_connect/screens/edit_employer_profile_screen.dart';
import 'package:rozgar_connect/screens/post_job_screen.dart';
import 'package:rozgar_connect/screens/employer_jobs_screen.dart';
import 'package:rozgar_connect/screens/employer_ongoing_jobs_screen.dart';
import 'package:rozgar_connect/screens/chat_screen.dart';
import 'package:rozgar_connect/screens/messages_screen.dart';

class EmployerDashboard extends StatefulWidget {
  final UserModel user;

  const EmployerDashboard({super.key, required this.user});

  @override
  State<EmployerDashboard> createState() => _EmployerDashboardState();
}

class _EmployerDashboardState extends State<EmployerDashboard> {
  final _authService = AuthService();
  final _userService = UserService();
  List<UserModel> _labourers = [];
  List<UserModel> _filteredLabourers = [];
  bool _isLoading = true;
  String? _selectedSkillFilter;

  @override
  void initState() {
    super.initState();
    _loadLabourers();
  }

  Future<void> _loadLabourers() async {
    setState(() => _isLoading = true);
    try {
      final labourers = await _userService.getAllLabourers();
      setState(() {
        _labourers = labourers;
        _filteredLabourers = labourers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading labourers: $e')),
        );
      }
    }
  }

  void _filterBySkill(String? skill) {
    setState(() {
      _selectedSkillFilter = skill;
      if (skill == null || skill.isEmpty) {
        _filteredLabourers = _labourers;
      } else {
        _filteredLabourers = _labourers.where((labourer) {
          return labourer.skills?.contains(skill) ?? false;
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Employer Dashboard'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          // My Chats
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            tooltip: 'My Chats',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      MessagesScreen(currentUser: user),
                ),
              );
            },
          ),
          // Ongoing jobs
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Ongoing Jobs',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      EmployerOngoingJobsScreen(employer: user),
                ),
              );
            },
          ),
          // My Jobs
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'My Job Listings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      EmployerJobsScreen(employer: user),
                ),
              );
            },
          ),
          // Edit profile
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Profile',
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      EditEmployerProfileScreen(user: user),
                ),
              );
              if (result == true) {
                setState(() {});
              }
            },
          ),
          // Sign out
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () async {
              await _authService.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Welcome Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              border: Border(
                bottom: BorderSide(color: Colors.blue[200]!),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${user.firstName}!',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Find and contact labourers for your jobs',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          ),

          // Filter Section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Text(
                  'Filter by Skill:',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedSkillFilter,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    hint: const Text('All Skills'),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('All Skills'),
                      ),
                      ...SkillsList.availableSkills.map((skill) {
                        return DropdownMenuItem<String>(
                          value: skill,
                          child: Text(skill),
                        );
                      }).toList(),
                    ],
                    onChanged: _filterBySkill,
                  ),
                ),
              ],
            ),
          ),

          // Labourers List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredLabourers.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No labourers found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_selectedSkillFilter != null)
                    TextButton(
                      onPressed: () => _filterBySkill(null),
                      child: const Text('Clear Filter'),
                    ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadLabourers,
              child: ListView.builder(
                padding:
                const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filteredLabourers.length,
                itemBuilder: (context, index) {
                  final labourer = _filteredLabourers[index];
                  return Card(
                    margin:
                    const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding:
                      const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange[100],
                        child: Icon(
                          Icons.person,
                          color: Colors.orange[700],
                        ),
                      ),
                      title: Text(
                        '${labourer.firstName} ${labourer.lastName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.location_on,
                                  size: 16,
                                  color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(labourer.location ?? 'N/A'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.phone,
                                  size: 16,
                                  color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(labourer.phoneNumber),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: labourer.skills
                                ?.map((skill) {
                              return Chip(
                                label: Text(
                                  skill,
                                  style: const TextStyle(
                                      fontSize: 12),
                                ),
                                backgroundColor:
                                Colors.blue[100],
                                padding: EdgeInsets.zero,
                                materialTapTargetSize:
                                MaterialTapTargetSize
                                    .shrinkWrap,
                              );
                            }).toList() ??
                                [],
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chat),
                            color: Colors.blue,
                            tooltip: 'Message',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      ChatScreen(
                                        currentUser: user,
                                        otherUserId:
                                        labourer.uid,
                                        otherUserName:
                                        '${labourer.firstName} ${labourer.lastName}',
                                      ),
                                ),
                              );
                            },
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.grey[400],
                          ),
                        ],
                      ),
                      onTap: () {
                        _showLabourerDetails(labourer);
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),

      // Floating "Post Job" button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PostJobScreen(employer: user),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Post Job'),
      ),
    );
  }

  void _showLabourerDetails(UserModel labourer) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${labourer.firstName} ${labourer.lastName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('CNIC', labourer.cnic ?? 'N/A'),
              _buildDetailRow('Phone', labourer.phoneNumber),
              _buildDetailRow('Location', labourer.location ?? 'N/A'),
              const SizedBox(height: 16),
              const Text(
                'Skills:',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: labourer.skills?.map((skill) {
                  return Chip(
                    label: Text(skill),
                    backgroundColor: Colors.blue[100],
                  );
                }).toList() ??
                    [],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style:
              const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}
