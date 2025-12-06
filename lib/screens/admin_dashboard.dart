import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/models/user_type.dart';
import 'package:rozgar_connect/models/job_model.dart';
import 'package:rozgar_connect/services/auth_service.dart';

class AdminDashboard extends StatefulWidget {
  final UserModel user;

  const AdminDashboard({super.key, required this.user});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          backgroundColor: Colors.redAccent,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign Out',
              onPressed: () async {
                await _authService.signOut();
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.people), text: 'Users'),
              Tab(icon: Icon(Icons.work), text: 'Jobs'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _UsersTab(),
            _JobsTab(),
          ],
        ),
      ),
    );
  }
}

//
// USERS TAB
//

enum _UserFilter { all, employers, labourers, admins }

class _UsersTab extends StatefulWidget {
  const _UsersTab();

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  _UserFilter _filter = _UserFilter.all;

  @override
  Widget build(BuildContext context) {
    final usersStream =
    FirebaseFirestore.instance.collection('users').snapshots();

    return Column(
      children: [
        // Filter chips
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filter == _UserFilter.all,
                onSelected: (_) => setState(() => _filter = _UserFilter.all),
              ),
              ChoiceChip(
                label: const Text('Employers'),
                selected: _filter == _UserFilter.employers,
                onSelected: (_) =>
                    setState(() => _filter = _UserFilter.employers),
              ),
              ChoiceChip(
                label: const Text('Labourers'),
                selected: _filter == _UserFilter.labourers,
                onSelected: (_) =>
                    setState(() => _filter = _UserFilter.labourers),
              ),
              ChoiceChip(
                label: const Text('Admins'),
                selected: _filter == _UserFilter.admins,
                onSelected: (_) => setState(() => _filter = _UserFilter.admins),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: usersStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Error loading users: ${snapshot.error}'),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return const Center(
                  child: Text('No users found.'),
                );
              }

              // Build list of {user, id, isDisabled}
              final rows = docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final user = UserModel.fromJson(data);
                final isDisabled = (data['isDisabled'] as bool?) ?? false;
                return {
                  'user': user,
                  'id': doc.id,
                  'isDisabled': isDisabled,
                };
              }).where((row) {
                final user = row['user'] as UserModel;
                switch (_filter) {
                  case _UserFilter.all:
                    return true;
                  case _UserFilter.employers:
                    return user.userType == UserType.employer;
                  case _UserFilter.labourers:
                    return user.userType == UserType.labourer;
                  case _UserFilter.admins:
                    return user.userType == UserType.admin;
                }
              }).toList();

              if (rows.isEmpty) {
                return const Center(
                  child: Text('No users match this filter.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final user = row['user'] as UserModel;
                  final docId = row['id'] as String;
                  final isDisabled = row['isDisabled'] as bool;

                  Color chipColor;
                  String chipText;
                  IconData icon;
                  switch (user.userType) {
                    case UserType.admin:
                      chipColor = Colors.redAccent;
                      chipText = 'Admin';
                      icon = Icons.security;
                      break;
                    case UserType.employer:
                      chipColor = Colors.blue;
                      chipText = 'Employer';
                      icon = Icons.business_center;
                      break;
                    case UserType.labourer:
                      chipColor = Colors.orange;
                      chipText = 'Labourer';
                      icon = Icons.engineering;
                      break;
                  }

                  return Card(
                    margin:
                    const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: chipColor.withOpacity(0.15),
                        child: Icon(icon, color: chipColor),
                      ),
                      title: Text(
                        '${user.firstName} ${user.lastName}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text('Phone: ${user.phoneNumber}'),
                          if (user.location != null &&
                              user.location!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text('Location: ${user.location}'),
                          ],
                          if (user.userType == UserType.labourer &&
                              (user.skills != null &&
                                  user.skills!.isNotEmpty)) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: user.skills!
                                  .map(
                                    (s) => Chip(
                                  label: Text(
                                    s,
                                    style:
                                    const TextStyle(fontSize: 11),
                                  ),
                                  backgroundColor: Colors.orange[50],
                                  materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                                ),
                              )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Chip(
                            label: Text(
                              chipText,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11),
                            ),
                            backgroundColor: chipColor,
                          ),
                          if (isDisabled) ...[
                            const SizedBox(height: 4),
                            const Chip(
                              label: Text(
                                'Disabled',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 11),
                              ),
                              backgroundColor: Colors.grey,
                            ),
                          ],
                        ],
                      ),
                      // tap = full profile dialog with enable/disable + reviews
                      onTap: () => _showUserDetailsDialog(
                        context: context,
                        user: user,
                        userId: docId,
                        isDisabled: isDisabled,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showUserDetailsDialog({
    required BuildContext context,
    required UserModel user,
    required String userId,
    required bool isDisabled,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${user.firstName} ${user.lastName}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Type', user.userType.name),
              const SizedBox(height: 8),
              _buildDetailRow('Phone', user.phoneNumber),
              if (user.cnic != null && user.cnic!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildDetailRow('CNIC', user.cnic!),
              ],
              if (user.location != null && user.location!.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildDetailRow('Location', user.location!),
              ],
              if (user.userType == UserType.labourer &&
                  (user.skills != null && user.skills!.isNotEmpty)) ...[
                const SizedBox(height: 12),
                const Text(
                  'Skills',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: user.skills!
                      .map((s) => Chip(label: Text(s)))
                      .toList(),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'Status: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    isDisabled ? 'Disabled' : 'Active',
                    style: TextStyle(
                      color: isDisabled ? Colors.red : Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // REVIEWS SECTION (for any user – works for employers + labourers)
              const Text(
                'Reviews',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              _UserReviewsSection(userId: user.uid),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () async {
              await _toggleUserDisabled(
                context: context,
                userId: userId,
                currentlyDisabled: isDisabled,
              );
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            child: Text(isDisabled ? 'Enable Account' : 'Disable Account'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }

  Future<void> _toggleUserDisabled({
    required BuildContext context,
    required String userId,
    required bool currentlyDisabled,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'isDisabled': !currentlyDisabled});

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentlyDisabled
                  ? 'User account enabled.'
                  : 'User account disabled.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update user: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

///
/// REVIEWS WIDGET (used in both Users tab + Jobs tab)
///
class _UserReviewsSection extends StatelessWidget {
  final String userId;

  const _UserReviewsSection({required this.userId});

  @override
  Widget build(BuildContext context) {
    final reviewsStream = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('reviews')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: reviewsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(8.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Text('Error loading reviews: ${snapshot.error}');
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return const Text(
            'No reviews yet.',
            style: TextStyle(color: Colors.grey),
          );
        }

        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;

            final ratingNum = data['rating'] as num?;
            final double? rating = ratingNum?.toDouble();

            final comment = data['comment'] as String? ?? '';
            final jobTitle = data['jobTitle'] as String? ?? 'Job';
            // reviewerName may be stored as employerName or reviewerName depending on your setup
            final reviewerName =
                data['reviewerName'] as String? ??
                    data['employerName'] as String? ??
                    'Reviewer';

            final ts = data['createdAt'];
            DateTime? createdAt;
            if (ts is Timestamp) {
              createdAt = ts.toDate();
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      jobTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'by $reviewerName',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                      ),
                    ),
                    if (rating != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          ...List.generate(
                            5,
                                (index) => Icon(
                              index < rating.round()
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 16,
                              color: Colors.amber,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            rating.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                    if (comment.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(comment),
                    ],
                    if (createdAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${createdAt.day}/${createdAt.month}/${createdAt.year}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

//
// JOBS TAB
//

enum _JobFilter { all, open, inProgress, closed }

class _JobsTab extends StatefulWidget {
  const _JobsTab();

  @override
  State<_JobsTab> createState() => _JobsTabState();
}

class _JobsTabState extends State<_JobsTab> {
  _JobFilter _filter = _JobFilter.all;

  @override
  Widget build(BuildContext context) {
    final jobsStream = FirebaseFirestore.instance
        .collection('jobs')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Column(
      children: [
        // Filter chips
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filter == _JobFilter.all,
                onSelected: (_) => setState(() => _filter = _JobFilter.all),
              ),
              ChoiceChip(
                label: const Text('Open'),
                selected: _filter == _JobFilter.open,
                onSelected: (_) => setState(() => _filter = _JobFilter.open),
              ),
              ChoiceChip(
                label: const Text('In Progress'),
                selected: _filter == _JobFilter.inProgress,
                onSelected: (_) =>
                    setState(() => _filter = _JobFilter.inProgress),
              ),
              ChoiceChip(
                label: const Text('Closed'),
                selected: _filter == _JobFilter.closed,
                onSelected: (_) => setState(() => _filter = _JobFilter.closed),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: jobsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Error loading jobs: ${snapshot.error}'),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return const Center(
                  child: Text('No jobs posted yet.'),
                );
              }

              final jobs = docs
                  .map((doc) => JobModel.fromDocument(doc))
                  .where((job) {
                final isInProgress =
                    job.isOpen && job.acceptedByLabourerId != null;
                final isOpen =
                    job.isOpen && job.acceptedByLabourerId == null;
                final isClosed = !job.isOpen;

                switch (_filter) {
                  case _JobFilter.all:
                    return true;
                  case _JobFilter.open:
                    return isOpen;
                  case _JobFilter.inProgress:
                    return isInProgress;
                  case _JobFilter.closed:
                    return isClosed;
                }
              }).toList();

              if (jobs.isEmpty) {
                return const Center(
                  child: Text('No jobs match this filter.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: jobs.length,
                itemBuilder: (context, index) {
                  final job = jobs[index];

                  final isInProgress =
                      job.isOpen && job.acceptedByLabourerId != null;

                  final statusText = job.isOpen
                      ? (isInProgress ? 'Accepted (In Progress)' : 'Open')
                      : 'Closed';

                  final statusColor = job.isOpen
                      ? (isInProgress ? Colors.orange : Colors.green)
                      : Colors.red;

                  final toggleLabel =
                  job.isOpen ? 'Close Job' : 'Open Job';

                  return Card(
                    margin:
                    const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: ListTile(
                      title: Text(
                        job.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            'Employer: ${job.employerName}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          if (job.location != null &&
                              job.location!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Location: ${job.location}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                          if (job.dailyWage != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Daily Wage: Rs ${job.dailyWage!.toStringAsFixed(0)}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                          if (job.acceptedByLabourerName != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Accepted by: ${job.acceptedByLabourerName}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            job.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Chip(
                                label: Text(
                                  statusText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                                backgroundColor: statusColor,
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () => _toggleJobOpenClose(
                                  context: context,
                                  job: job,
                                ),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  minimumSize: const Size(0, 32),
                                ),
                                child: Text(
                                  toggleLabel,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      // tap = full job details + profile buttons
                      onTap: () => _showJobDetails(context, job),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showJobDetails(BuildContext context, JobModel job) {
    final isInProgress = job.isOpen && job.acceptedByLabourerId != null;
    final toggleLabel = job.isOpen ? 'Close Job' : 'Open Job';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(job.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Employer: ${job.employerName}'),
              const SizedBox(height: 4),
              if (job.location != null && job.location!.isNotEmpty) ...[
                Text('Location: ${job.location}'),
                const SizedBox(height: 4),
              ],
              if (job.dailyWage != null) ...[
                Text('Daily Wage: Rs ${job.dailyWage!.toStringAsFixed(0)}'),
                const SizedBox(height: 4),
              ],
              const SizedBox(height: 8),
              const Text(
                'Description:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(job.description),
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
              const SizedBox(height: 16),
              if (isInProgress) ...[
                const Text(
                  'Accepted Labourer:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(job.acceptedByLabourerName ?? 'Unknown'),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          // View employer profile (with reviews)
          TextButton(
            onPressed: () =>
                _openUserProfile(context, job.employerId),
            child: const Text('View Employer'),
          ),
          // View labourer profile if accepted (with reviews)
          if (job.acceptedByLabourerId != null)
            TextButton(
              onPressed: () => _openUserProfile(
                  context, job.acceptedByLabourerId!),
              child: const Text('View Labourer'),
            ),
          // Open/Close job
          TextButton(
            onPressed: () async {
              await _toggleJobOpenClose(context: context, job: job);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(toggleLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleJobOpenClose({
    required BuildContext context,
    required JobModel job,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('jobs')
          .doc(job.id)
          .update({'isOpen': !job.isOpen});

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              job.isOpen ? 'Job closed for new applicants.' : 'Job opened.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update job: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Fetches a user by ID and shows a read-only profile dialog (for employer/labourer).
  Future<void> _openUserProfile(BuildContext context, String userId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!doc.exists) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User not found')),
          );
        }
        return;
      }

      final data = doc.data() as Map<String, dynamic>;
      final user = UserModel.fromJson(data);
      final isDisabled = (data['isDisabled'] as bool?) ?? false;

      if (!context.mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${user.firstName} ${user.lastName}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildUserDetailRow('Type', user.userType.name),
                const SizedBox(height: 8),
                _buildUserDetailRow('Phone', user.phoneNumber),
                if (user.cnic != null && user.cnic!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildUserDetailRow('CNIC', user.cnic!),
                ],
                if (user.location != null && user.location!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildUserDetailRow('Location', user.location!),
                ],
                if (user.userType == UserType.labourer &&
                    (user.skills != null && user.skills!.isNotEmpty)) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Skills',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: user.skills!
                        .map((s) => Chip(label: Text(s)))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text(
                      'Status: ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      isDisabled ? 'Disabled' : 'Active',
                      style: TextStyle(
                        color: isDisabled ? Colors.red : Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reviews',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                _UserReviewsSection(userId: user.uid),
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
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load user profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildUserDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }
}
