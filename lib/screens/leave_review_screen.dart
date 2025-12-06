import 'package:flutter/material.dart';
import 'package:rozgar_connect/models/job_model.dart';
import 'package:rozgar_connect/models/user_model.dart';
import 'package:rozgar_connect/services/job_service.dart';
import 'package:rozgar_connect/services/user_service.dart';

class LeaveReviewScreen extends StatefulWidget {
  final JobModel job;
  final String labourerId;
  final String labourerName;
  final String employerName;

  const LeaveReviewScreen({
    super.key,
    required this.job,
    required this.labourerId,
    required this.labourerName,
    required this.employerName,
  });

  @override
  State<LeaveReviewScreen> createState() => _LeaveReviewScreenState();
}

class _LeaveReviewScreenState extends State<LeaveReviewScreen> {
  int _rating = 5;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  final JobService _jobService = JobService();
  final UserService _userService = UserService();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating < 1 || _rating > 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final comment = _commentController.text.trim();

      // 1) Mark job as completed and store review info
      await _jobService.completeJob(
        jobId: widget.job.id,
        rating: _rating,
        reviewComment: comment,
      );

      // 2) Add review to labourer profile
      final review = LabourerReview(
        rating: _rating,
        comment: comment,
        employerName: widget.employerName,
        jobTitle: widget.job.title,
      );

      await _userService.addReviewToLabourer(
        labourerId: widget.labourerId,
        review: review,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job completed and review submitted!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(); // close review screen
      Navigator.of(context).pop(); // go back from ongoing jobs list
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit review: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildStar(int index) {
    final filled = index <= _rating;
    return IconButton(
      onPressed: () {
        setState(() {
          _rating = index;
        });
      },
      icon: Icon(
        filled ? Icons.star : Icons.star_border,
        color: Colors.amber,
        size: 32,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Job & Review'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              job.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('Labourer: ${widget.labourerName}'),
            const SizedBox(height: 4),
            Text('Job Description: ${job.description}'),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            const Text(
              'Rate this labourer',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                _buildStar(1),
                _buildStar(2),
                _buildStar(3),
                _buildStar(4),
                _buildStar(5),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Write a review (optional)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Share your experience working with this labourer',
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  'Submit Review & Complete Job',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
