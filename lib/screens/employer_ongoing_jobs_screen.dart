import 'package:flutter/material.dart';
import 'package:rozgar_connect/models/job_model.dart';
import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/screens/chat_screen.dart';
import 'package:rozgar_connect/screens/leave_review_screen.dart';
import 'package:rozgar_connect/services/job_service.dart';

class EmployerOngoingJobsScreen extends StatelessWidget {
  final UserModel employer;

  EmployerOngoingJobsScreen({super.key, required this.employer});

  final JobService _jobService = JobService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ongoing Jobs'),
      ),
      body: StreamBuilder<List<JobModel>>(
        stream: _jobService.streamOngoingJobsForEmployer(employer.uid),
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
              child: Text('No ongoing jobs right now.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: jobs.length,
            itemBuilder: (context, index) {
              final job = jobs[index];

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
                      Text(job.description),
                      const SizedBox(height: 8),
                      if (job.acceptedByLabourerName != null) ...[
                        Row(
                          children: [
                            const Icon(Icons.engineering, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Labourer: ${job.acceptedByLabourerName}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 16),
                          const SizedBox(width: 4),
                          Text(job.location ?? 'N/A'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.money, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            'Daily wage: Rs ${job.dailyWage?.toStringAsFixed(0) ?? 'N/A'}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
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
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          if (job.acceptedByLabourerId != null)
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ChatScreen(
                                      currentUser: employer,
                                      otherUserId:
                                      job.acceptedByLabourerId!,
                                      otherUserName:
                                      job.acceptedByLabourerName ??
                                          'Labourer',
                                      jobId: job.id,
                                      jobTitle: job.title,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.chat),
                              label: const Text('Message Labourer'),
                            ),
                          if (job.acceptedByLabourerId != null)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => LeaveReviewScreen(
                                      job: job,
                                      labourerId: job.acceptedByLabourerId!,
                                      labourerName:
                                      job.acceptedByLabourerName ??
                                          'Labourer',
                                      employerName:
                                      '${employer.firstName} ${employer.lastName}',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.check),
                              label: const Text('Mark Complete'),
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
}
