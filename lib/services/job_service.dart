import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rozgar_connect/models/job_model.dart';
import 'package:rozgar_connect/models/user_model.dart';

class JobService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _jobsCollection = 'jobs';

  // Create a new job (used by employer when posting)
  Future<void> createJob(JobModel job) async {
    await _firestore.collection(_jobsCollection).add(job.toMap());
  }

  // 🧑‍💼 Jobs for a specific employer (all, for "My Job Listings")
  Stream<List<JobModel>> streamJobsForEmployer(String employerId) {
    return _firestore
        .collection(_jobsCollection)
        .where('employerId', isEqualTo: employerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => JobModel.fromDocument(doc)).toList();
    });
  }

  // 👷‍♂️ All OPEN jobs for labourer
  // We fetch all open jobs, then filter by skills on the client side.
  Stream<List<JobModel>> streamOpenJobsForLabourer(
      List<String>? labourerSkills) {
    return _firestore
        .collection(_jobsCollection)
        .where('isOpen', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final jobs =
      snapshot.docs.map((doc) => JobModel.fromDocument(doc)).toList();

      if (labourerSkills == null || labourerSkills.isEmpty) {
        // If labourer has no skills set, just show all open jobs
        return jobs;
      }

      // Filter: show jobs that either have no requiredSkills,
      // or share at least one skill with the labourer.
      return jobs.where((job) {
        if (job.requiredSkills.isEmpty) return true;
        return job.requiredSkills.any((skill) => labourerSkills.contains(skill));
      }).toList();
    });
  }

  // ✅ Labourer accepts a job
  Future<void> acceptJob({
    required String jobId,
    required UserModel labourer,
  }) async {
    final jobRef = _firestore.collection(_jobsCollection).doc(jobId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(jobRef);

      if (!snapshot.exists) {
        throw 'Job no longer exists.';
      }

      final data = snapshot.data() as Map<String, dynamic>;
      final isOpen = data['isOpen'] as bool? ?? true;
      final alreadyTaken = data['acceptedByLabourerId'] != null;

      if (!isOpen || alreadyTaken) {
        throw 'This job has already been taken by someone else.';
      }

      transaction.update(jobRef, {
        'isOpen': false,
        'acceptedByLabourerId': labourer.uid,
        'acceptedByLabourerName':
        '${labourer.firstName} ${labourer.lastName}',
        'acceptedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // 🔁 NEW: Ongoing jobs for a labourer (accepted by them but not completed)
  Stream<List<JobModel>> streamOngoingJobsForLabourer(String labourerId) {
    return _firestore
        .collection(_jobsCollection)
        .where('acceptedByLabourerId', isEqualTo: labourerId)
        .orderBy('acceptedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final jobs =
      snapshot.docs.map((doc) => JobModel.fromDocument(doc)).toList();
      return jobs.where((job) => !job.isCompleted).toList();
    });
  }

  // 🔁 NEW: Ongoing jobs for an employer (accepted but not completed)
  Stream<List<JobModel>> streamOngoingJobsForEmployer(String employerId) {
    return _firestore
        .collection(_jobsCollection)
        .where('employerId', isEqualTo: employerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final jobs =
      snapshot.docs.map((doc) => JobModel.fromDocument(doc)).toList();
      return jobs
          .where((job) =>
      job.acceptedByLabourerId != null && !job.isCompleted)
          .toList();
    });
  }

  // ✅ NEW: Employer marks job as completed and stores review info on job
  Future<void> completeJob({
    required String jobId,
    required int rating,
    required String reviewComment,
  }) async {
    final jobRef = _firestore.collection(_jobsCollection).doc(jobId);

    await jobRef.update({
      'isCompleted': true,
      'completedAt': FieldValue.serverTimestamp(),
      'reviewRating': rating,
      'reviewComment': reviewComment,
    });
  }
}
