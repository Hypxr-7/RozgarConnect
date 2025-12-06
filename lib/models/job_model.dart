import 'package:cloud_firestore/cloud_firestore.dart';

class JobModel {
  final String id;
  final String employerId;
  final String employerName;
  final String title;
  final String description;
  final String? location;
  final List<String> requiredSkills;
  final double? dailyWage;
  final DateTime createdAt;

  /// Old flag – still used to know if job is available to accept
  final bool isOpen;

  // For acceptance
  final String? acceptedByLabourerId;
  final String? acceptedByLabourerName;
  final DateTime? acceptedAt;

  // NEW: completion + review
  final bool isCompleted;
  final DateTime? completedAt;
  final int? reviewRating; // 1–5
  final String? reviewComment;

  JobModel({
    this.id = '',
    required this.employerId,
    required this.employerName,
    required this.title,
    required this.description,
    this.location,
    this.requiredSkills = const [],
    this.dailyWage,
    DateTime? createdAt,
    this.isOpen = true,
    this.acceptedByLabourerId,
    this.acceptedByLabourerName,
    this.acceptedAt,
    this.isCompleted = false,
    this.completedAt,
    this.reviewRating,
    this.reviewComment,
  }) : createdAt = createdAt ?? DateTime.now();

  JobModel copyWith({
    String? id,
    String? employerId,
    String? employerName,
    String? title,
    String? description,
    String? location,
    List<String>? requiredSkills,
    double? dailyWage,
    DateTime? createdAt,
    bool? isOpen,
    String? acceptedByLabourerId,
    String? acceptedByLabourerName,
    DateTime? acceptedAt,
    bool? isCompleted,
    DateTime? completedAt,
    int? reviewRating,
    String? reviewComment,
  }) {
    return JobModel(
      id: id ?? this.id,
      employerId: employerId ?? this.employerId,
      employerName: employerName ?? this.employerName,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      requiredSkills: requiredSkills ?? this.requiredSkills,
      dailyWage: dailyWage ?? this.dailyWage,
      createdAt: createdAt ?? this.createdAt,
      isOpen: isOpen ?? this.isOpen,
      acceptedByLabourerId:
      acceptedByLabourerId ?? this.acceptedByLabourerId,
      acceptedByLabourerName:
      acceptedByLabourerName ?? this.acceptedByLabourerName,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      reviewRating: reviewRating ?? this.reviewRating,
      reviewComment: reviewComment ?? this.reviewComment,
    );
  }

  /// Used when writing to Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employerId': employerId,
      'employerName': employerName,
      'title': title,
      'description': description,
      'location': location,
      'requiredSkills': requiredSkills,
      'dailyWage': dailyWage,
      'createdAt': Timestamp.fromDate(createdAt),
      'isOpen': isOpen,
      'acceptedByLabourerId': acceptedByLabourerId,
      'acceptedByLabourerName': acceptedByLabourerName,
      'acceptedAt':
      acceptedAt != null ? Timestamp.fromDate(acceptedAt!) : null,
      'isCompleted': isCompleted,
      'completedAt':
      completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'reviewRating': reviewRating,
      'reviewComment': reviewComment,
    };
  }

  /// Used when reading from Firestore
  factory JobModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // createdAt can be Timestamp (new docs) or String (old docs)
    final rawCreatedAt = data['createdAt'];
    DateTime createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    // acceptedAt can also be Timestamp or String or null
    final rawAcceptedAt = data['acceptedAt'];
    DateTime? acceptedAt;
    if (rawAcceptedAt is Timestamp) {
      acceptedAt = rawAcceptedAt.toDate();
    } else if (rawAcceptedAt is String) {
      acceptedAt = DateTime.tryParse(rawAcceptedAt);
    } else {
      acceptedAt = null;
    }

    // completedAt
    final rawCompletedAt = data['completedAt'];
    DateTime? completedAt;
    if (rawCompletedAt is Timestamp) {
      completedAt = rawCompletedAt.toDate();
    } else if (rawCompletedAt is String) {
      completedAt = DateTime.tryParse(rawCompletedAt);
    } else {
      completedAt = null;
    }

    final rawDailyWage = data['dailyWage'];
    double? dailyWage;
    if (rawDailyWage is int) {
      dailyWage = rawDailyWage.toDouble();
    } else if (rawDailyWage is double) {
      dailyWage = rawDailyWage;
    } else {
      dailyWage = null;
    }

    // reviewRating might be int or double
    final rawRating = data['reviewRating'];
    int? reviewRating;
    if (rawRating is int) {
      reviewRating = rawRating;
    } else if (rawRating is double) {
      reviewRating = rawRating.toInt();
    }

    return JobModel(
      id: doc.id,
      employerId: data['employerId'] as String,
      employerName: data['employerName'] as String,
      title: data['title'] as String,
      description: data['description'] as String,
      location: data['location'] as String?,
      requiredSkills:
      (data['requiredSkills'] as List<dynamic>? ?? []).cast<String>(),
      dailyWage: dailyWage,
      createdAt: createdAt,
      isOpen: data['isOpen'] as bool? ?? true,
      acceptedByLabourerId: data['acceptedByLabourerId'] as String?,
      acceptedByLabourerName: data['acceptedByLabourerName'] as String?,
      acceptedAt: acceptedAt,
      isCompleted: data['isCompleted'] as bool? ?? false,
      completedAt: completedAt,
      reviewRating: reviewRating,
      reviewComment: data['reviewComment'] as String?,
    );
  }
}
