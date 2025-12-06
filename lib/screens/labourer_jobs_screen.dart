import 'package:flutter/material.dart';
import 'package:rozgar_connect/models/job_model.dart';
import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/screens/chat_screen.dart';
import 'package:rozgar_connect/services/job_service.dart';

class LabourerJobsScreen extends StatelessWidget {
  final UserModel user;
  LabourerJobsScreen({super.key, required this.user});

  final JobService _jobService = JobService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Available Jobs'),
      ),
      body: StreamBuilder<List<JobModel>>(
        stream: _jobService.streamOpenJobsForLabourer(user.skills),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading jobs: ${snapshot.error}'),
            );
          }

          final jobs = snapshot.data ?? [];

          if (jobs.isEmpty) {
            return const Center(
              child: Text('No jobs available right now.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: jobs.length,
            itemBuilder: (context, index) {
              final job = jobs[index];
              final labourerSkills = user.skills ?? [];
              final matchedSkills = labourerSkills
                  .where((s) => job.requiredSkills.contains(s))
                  .toList();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        job.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      Row(
                        children: [
                          Icon(Icons.location_on,
                              size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(job.location ?? 'N/A'),
                        ],
                      ),
                      const SizedBox(height: 4),

                      Row(
                        children: [
                          Icon(Icons.money,
                              size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text('Daily wage: Rs ${job.dailyWage?.toStringAsFixed(0) ?? 'N/A'}'),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (job.requiredSkills.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: job.requiredSkills.map((skill) {
                            final isMatch = matchedSkills.contains(skill);
                            return Chip(
                              label: Text(skill),
                              backgroundColor: isMatch
                                  ? Colors.green[100]
                                  : Colors.grey[200],
                            );
                          }).toList(),
                        ),

                      const SizedBox(height: 12),

                      /// FIXED BUTTON AREA — NO MORE OVERFLOW
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _showJobDetails(context, job),
                            child: const Text('Details'),
                          ),

                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatScreen(
                                    currentUser: user,
                                    otherUserId: job.employerId,
                                    otherUserName: job.employerName,
                                    jobId: job.id,
                                    jobTitle: job.title,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.chat),
                            label: const Text('Message Employer'),
                          ),

                          ElevatedButton.icon(
                            onPressed: () => _handleAcceptJob(context, job),
                            icon: const Icon(Icons.check),
                            label: const Text('Accept Job'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showJobDetails(BuildContext context, JobModel job) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(job.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(job.description),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.person, size: 16),
                  const SizedBox(width: 4),
                  Text('Employer: ${job.employerName}'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16),
                  const SizedBox(width: 4),
                  Text(job.location ?? 'N/A'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.money, size: 16),
                  const SizedBox(width: 4),
                  Text('Daily wage: Rs ${job.dailyWage?.toStringAsFixed(0) ?? 'N/A'}'),
                ],
              ),
              const SizedBox(height: 12),
              if (job.requiredSkills.isNotEmpty) ...[
                const Text(
                  'Required Skills:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: job.requiredSkills
                      .map((s) => Chip(label: Text(s)))
                      .toList(),
                ),
              ],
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

  Future<void> _handleAcceptJob(BuildContext context, JobModel job) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accept Job'),
        content: Text(
            'Are you sure you want to accept "${job.title}"? The employer will expect you to show up.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, accept'),
          ),
        ],
      ),
    ) ??
        false;

    if (!confirm) return;

    try {
      await _jobService.acceptJob(jobId: job.id, labourer: user);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job accepted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
