import 'user_type.dart';

class LabourerReview {
  final int rating; // 1–5
  final String comment;
  final String employerName;
  final String jobTitle;
  final DateTime createdAt;

  LabourerReview({
    required this.rating,
    required this.comment,
    required this.employerName,
    required this.jobTitle,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'rating': rating,
      'comment': comment,
      'employerName': employerName,
      'jobTitle': jobTitle,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory LabourerReview.fromJson(Map<String, dynamic> json) {
    return LabourerReview(
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment'] as String? ?? '',
      employerName: json['employerName'] as String? ?? 'Employer',
      jobTitle: json['jobTitle'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class UserModel {
  final String uid;
  final UserType userType;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final String? cnic; // Only for labourers
  final String? location; // Only for labourers
  final List<String>? skills; // Only for labourers

  // NEW: Reviews for labourers
  final List<LabourerReview>? reviews;
  
  // Admin can disable accounts
  final bool isDisabled;

  UserModel({
    required this.uid,
    required this.userType,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    this.cnic,
    this.location,
    this.skills,
    this.reviews,
    this.isDisabled = false,
  });

  // Convenience: average rating (0 if no reviews)
  double get averageRating {
    final list = reviews ?? [];
    if (list.isEmpty) return 0;
    final sum = list.fold<int>(0, (acc, r) => acc + r.rating);
    return sum / list.length;
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'userType': userType.name,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'cnic': cnic,
      'location': location,
      'skills': skills,
      'reviews': reviews?.map((r) => r.toJson()).toList(),
      'isDisabled': isDisabled,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final reviewsJson = (json['reviews'] as List<dynamic>?) ?? [];

    return UserModel(
      uid: json['uid'] as String,
      userType: UserType.values.firstWhere(
            (e) => e.name == json['userType'],
        orElse: () => UserType.labourer,
      ),
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
      phoneNumber: json['phoneNumber'] as String,
      cnic: json['cnic'] as String?,
      location: json['location'] as String?,
      skills: (json['skills'] as List<dynamic>?)?.cast<String>(),
      reviews: reviewsJson
          .map((e) =>
          LabourerReview.fromJson(e as Map<String, dynamic>))
          .toList(),
      isDisabled: json['isDisabled'] as bool? ?? false,
    );
  }
}
