import 'package:flutter/material.dart';
import 'package:rozgar_connect/models/job_model.dart';
import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/services/job_service.dart';

class EmployerJobsScreen extends StatelessWidget {
  final UserModel employer;

  const EmployerJobsScreen({super.key, required this.employer});

  @override
  Widget build(BuildContext context) {
    final jobService = JobService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Job Listings'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: StreamBuilder<List<JobModel>>(
        stream: jobService.streamJobsForEmployer(employer.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading jobs: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          final jobs = snapshot.data ?? [];

          if (jobs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.work_off,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'You have not posted any jobs yet.',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.0),
                    child: Text(
                      'Tap the "Post Job" button on your dashboard to create your first job listing.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: jobs.length,
            itemBuilder: (context, index) {
              final job = jobs[index];

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text(
                    job.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      if (job.location != null && job.location!.isNotEmpty)
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(job.location!),
                          ],
                        ),
                      if (job.dailyWage != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.attach_money,
                                size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text('Daily wage: ${job.dailyWage!.toStringAsFixed(0)}'),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        job.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: job.requiredSkills.map((skill) {
                          return Chip(
                            label: Text(
                              skill,
                              style: const TextStyle(fontSize: 12),
                            ),
                            backgroundColor: Colors.blue[50],
                            materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        job.isOpen ? Icons.lock_open : Icons.lock,
                        color: job.isOpen ? Colors.green : Colors.red,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        job.isOpen ? 'Open' : 'Closed',
                        style: TextStyle(
                          fontSize: 12,
                          color: job.isOpen ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                  onTap: () {
                    _showJobDetails(context, job);
                  },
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
              if (job.location != null && job.location!.isNotEmpty) ...[
                const Text(
                  'Location:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(job.location!),
                const SizedBox(height: 12),
              ],
              if (job.dailyWage != null) ...[
                const Text(
                  'Daily Wage:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(job.dailyWage!.toStringAsFixed(0)),
                const SizedBox(height: 12),
              ],
              const Text(
                'Description:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(job.description),
              const SizedBox(height: 12),
              if (job.requiredSkills.isNotEmpty) ...[
                const Text(
                  'Required Skills:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: job.requiredSkills.map((skill) {
                    return Chip(
                      label: Text(skill),
                      backgroundColor: Colors.blue[50],
                    );
                  }).toList(),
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
}
