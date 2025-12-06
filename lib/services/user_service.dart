import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rozgar_connect/models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _usersCollection = 'users';

  // Create user profile in Firestore
  Future<void> createUserProfile(UserModel user) async {
    try {
      print('📝 Creating user profile for: ${user.uid}');
      print('📝 User type: ${user.userType}');
      print('📝 User data: ${user.toJson()}');

      await _firestore.collection(_usersCollection).doc(user.uid).set(
        user.toJson(),
        SetOptions(merge: false),
      );

      print('✅ User profile created successfully');

      // Verify the document was actually created
      final doc =
      await _firestore.collection(_usersCollection).doc(user.uid).get();
      print('✅ Document verification - exists: ${doc.exists}');
    } on FirebaseException catch (e) {
      print('❌ FirebaseException: ${e.code} - ${e.message}');
      print('❌ Plugin: ${e.plugin}');
      throw 'Failed to create user profile: [${e.code}] ${e.message}';
    } catch (e) {
      print('❌ Failed to create user profile: $e');
      throw 'Failed to create user profile: $e';
    }
  }

  // Get user profile from Firestore
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      print('🔍 Getting user profile for: $uid');

      DocumentSnapshot doc =
      await _firestore.collection(_usersCollection).doc(uid).get();

      print('🔍 Document exists: ${doc.exists}');

      if (doc.exists) {
        print('✅ User profile found');
        return UserModel.fromJson(doc.data() as Map<String, dynamic>);
      }

      print('⚠️ User profile not found');
      return null;
    } catch (e) {
      print('❌ Failed to get user profile: $e');
      throw 'Failed to get user profile: $e';
    }
  }

  // Stream user profile from Firestore (for real-time updates)
  Stream<UserModel?> getUserProfileStream(String uid) {
    print('🔍 Setting up stream for user profile: $uid');
    return _firestore
        .collection(_usersCollection)
        .doc(uid)
        .snapshots()
        .map((doc) {
      print('🔍 Stream update - Document exists: ${doc.exists}');
      if (doc.exists) {
        print('✅ Stream - User profile found');
        return UserModel.fromJson(doc.data() as Map<String, dynamic>);
      }
      print('⚠️ Stream - User profile not found');
      return null;
    });
  }

  // Update user profile
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).update(data);
    } catch (e) {
      throw 'Failed to update user profile: $e';
    }
  }

  // Delete user profile
  Future<void> deleteUserProfile(String uid) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).delete();
    } catch (e) {
      throw 'Failed to delete user profile: $e';
    }
  }

  // Search labourers by skills
  Future<List<UserModel>> searchLabourersBySkills(List<String> skills) async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('userType', isEqualTo: 'labourer')
          .where('skills', arrayContainsAny: skills)
          .get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw 'Failed to search labourers: $e';
    }
  }

  // Get all labourers
  Future<List<UserModel>> getAllLabourers() async {
    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('userType', isEqualTo: 'labourer')
          .get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw 'Failed to get labourers: $e';
    }
  }

  // ⭐ NEW: Add a review for a labourer
  Future<void> addReviewToLabourer({
    required String labourerId,
    required LabourerReview review,
  }) async {
    try {
      await _firestore.collection(_usersCollection).doc(labourerId).update({
        'reviews': FieldValue.arrayUnion([review.toJson()]),
      });
    } catch (e) {
      throw 'Failed to add review: $e';
    }
  }
}
