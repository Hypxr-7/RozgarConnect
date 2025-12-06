import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const String _emailDomain = '@rozgarconnect.com';

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state changes stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Verification ID for phone authentication
  String? _verificationId;
  String? _storedPhoneNumber;
  String? _storedPassword;
  int? _resendToken;

  // Convert phone number to fake email
  String _phoneToEmail(String phoneNumber) {
    // Remove all non-digit characters
    String cleanPhone = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    // Remove leading country code if present (e.g., +91)
    if (cleanPhone.length > 10) {
      cleanPhone = cleanPhone.substring(cleanPhone.length - 10);
    }
    return '$cleanPhone$_emailDomain';
  }

  // REGISTRATION: Step 1 - Request OTP for new user
  Future<void> requestSignUpOtp({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      // Store password temporarily for linking after OTP verification
      _storedPassword = password;
      _storedPhoneNumber = phoneNumber;

      // Start phone verification
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification (on Android) - rarely happens
          await _completeSignUp(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          throw _handleAuthException(e);
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // REGISTRATION: Step 2 - Verify OTP and complete signup
  Future<UserCredential?> verifyOtpAndSignUp(String otp) async {
    try {
      if (_verificationId == null) {
        throw 'Verification ID not found. Please request OTP again.';
      }

      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      return await _completeSignUp(credential);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Complete signup by creating user with phone auth and linking email/password
  Future<UserCredential?> _completeSignUp(PhoneAuthCredential phoneCredential) async {
    try {
      // Sign in with phone credential
      UserCredential userCredential = await _auth.signInWithCredential(phoneCredential);

      // Create fake email from phone number
      String fakeEmail = _phoneToEmail(_storedPhoneNumber!);

      // Link email/password credential for direct login
      AuthCredential emailCredential = EmailAuthProvider.credential(
        email: fakeEmail,
        password: _storedPassword!,
      );

      await userCredential.user?.linkWithCredential(emailCredential);

      // Store phone number in display name for easy retrieval
      await userCredential.user?.updateDisplayName(_storedPhoneNumber);

      // Force token refresh to ensure Firestore recognizes the authenticated user
      await userCredential.user?.getIdToken(true);

      print('✅ Auth token refreshed for user: ${userCredential.user?.uid}');

      return userCredential;
    } on FirebaseAuthException catch (e) {
      // If user already exists with this phone, sign out and throw error
      if (e.code == 'credential-already-in-use' || e.code == 'email-already-in-use') {
        await _auth.signOut();
        throw 'An account with this phone number already exists. Please sign in instead.';
      }
      throw _handleAuthException(e);
    }
  }

  // LOGIN: Sign in with phone number and password (using fake email)
  Future<UserCredential?> signIn({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      // Convert phone to fake email
      String fakeEmail = _phoneToEmail(phoneNumber);

      // Sign in with email and password
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: fakeEmail,
        password: password,
      );

      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // FORGOT PASSWORD: Step 1 - Request OTP for password reset
  Future<void> requestPasswordResetOtp({
    required String phoneNumber,
  }) async {
    try {
      _storedPhoneNumber = phoneNumber;

      // Start phone verification
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification - store credential
          _verificationId = 'auto-verified';
        },
        verificationFailed: (FirebaseAuthException e) {
          throw _handleAuthException(e);
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // FORGOT PASSWORD: Step 2 - Verify OTP for password reset
  Future<bool> verifyPasswordResetOtp(String otp) async {
    try {
      if (_verificationId == null) {
        throw 'Verification ID not found. Please request OTP again.';
      }

      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      // Temporarily sign in with phone credential to verify
      UserCredential userCredential = await _auth.signInWithCredential(credential);

      // Verification successful
      return userCredential.user != null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // FORGOT PASSWORD: Step 3 - Reset password after OTP verification
  Future<void> resetPassword(String newPassword) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) {
        throw 'No user found. Please verify OTP first.';
      }

      // Update password
      await user.updatePassword(newPassword);

      // Clear stored data
      _verificationId = null;
      _storedPhoneNumber = null;
      _storedPassword = null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
    _verificationId = null;
    _storedPassword = null;
    _storedPhoneNumber = null;
    _resendToken = null;
  }

  // PROFILE UPDATE: Step 1 - Request OTP for profile update
  Future<void> requestProfileUpdateOtp({
    required String phoneNumber,
  }) async {
    try {
      _storedPhoneNumber = phoneNumber;

      // Start phone verification
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification
          _verificationId = 'auto-verified';
        },
        verificationFailed: (FirebaseAuthException e) {
          throw _handleAuthException(e);
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // PROFILE UPDATE: Step 2 - Verify OTP for profile update
  Future<bool> verifyProfileUpdateOtp(String otp) async {
    try {
      if (_verificationId == null) {
        throw 'Verification ID not found. Please request OTP again.';
      }

      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw 'No user is currently signed in.';
      }

      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      // Update the phone number on the current user
      // This verifies the OTP without changing authentication
      await currentUser.updatePhoneNumber(credential);

      print('✅ Phone credential verified and updated');

      // Clear the verification data
      _verificationId = null;
      _storedPhoneNumber = null;

      // Verification successful
      return true;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Resend OTP
  Future<void> resendOtp() async {
    if (_storedPhoneNumber == null) {
      throw 'Phone number not found. Please start the process again.';
    }

    await _auth.verifyPhoneNumber(
      phoneNumber: _storedPhoneNumber!,
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Handle auto-verification
      },
      verificationFailed: (FirebaseAuthException e) {
        throw _handleAuthException(e);
      },
      codeSent: (String verificationId, int? resendToken) {
        _verificationId = verificationId;
        _resendToken = resendToken;
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },
      timeout: const Duration(seconds: 60),
      forceResendingToken: _resendToken,
    );
  }

  // Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak. Use at least 6 characters.';
      case 'invalid-phone-number':
        return 'The phone number is not valid.';
      case 'invalid-verification-code':
        return 'The verification code is invalid.';
      case 'session-expired':
        return 'The verification code has expired. Please request a new one.';
      case 'quota-exceeded':
        return 'SMS quota exceeded. Please try again later.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this phone number.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        return 'Invalid phone number or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      case 'requires-recent-login':
        return 'Please sign in again to change your password.';
      default:
        return e.message ?? 'An error occurred. Please try again.';
    }
  }
}
