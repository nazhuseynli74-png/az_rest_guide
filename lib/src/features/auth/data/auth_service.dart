import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../domain/app_contracts.dart';
import '../../../notifications/notification_service.dart';
import '../../../utils/app_exception.dart';

class AuthService implements AuthGateway {
  AuthService._();

  static final AuthService instance = AuthService._();
  static const Set<String> _adminEmails = {'admin@azrestguide.com'};
  static const Set<String> _ownerEmails = {'owner@azrestguide.com'};

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<UserCredential> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _safeUpsertUserProfile(credential.user, provider: 'password');
      return credential;
    } on FirebaseAuthException catch (error) {
      throw _mapAuthException(error);
    } catch (error) {
      throw asAppException(error, fallback: 'Giris mumkun olmadi.');
    }
  }

  @override
  Future<UserCredential> createUserWithEmail(String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _safeUpsertUserProfile(
        credential.user,
        provider: 'password',
        isNewUser: true,
      );
      return credential;
    } on FirebaseAuthException catch (error) {
      throw _mapAuthException(error);
    } catch (error) {
      throw asAppException(error, fallback: 'Hesab yaradilmadi.');
    }
  }

  @override
  Future<bool> emailAccountExists(String email) async {
    try {
      // ignore: deprecated_member_use
      final methods = await _auth.fetchSignInMethodsForEmail(email);
      return methods.isNotEmpty;
    } on FirebaseAuthException catch (error) {
      throw _mapAuthException(error);
    } catch (error) {
      throw asAppException(error, fallback: 'Email yoxlanisi mumkun olmadi.');
    }
  }

  @override
  Future<UserCredential> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({'prompt': 'select_account'});
        final credential = await _auth.signInWithPopup(provider);
        await _safeUpsertUserProfile(
          credential.user,
          provider: 'google',
          isNewUser: credential.additionalUserInfo?.isNewUser ?? false,
        );
        return credential;
      }
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) {
        throw const AppException('Google girisi tamamlanmadi.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _auth.signInWithCredential(credential);
      await _safeUpsertUserProfile(
        userCredential.user,
        provider: 'google',
        isNewUser: userCredential.additionalUserInfo?.isNewUser ?? false,
      );
      return userCredential;
    } on GoogleSignInException catch (error) {
      throw AppException(error.description ?? 'Google girisi mumkun olmadi.');
    } on FirebaseAuthException catch (error) {
      throw _mapAuthException(error);
    } catch (error) {
      throw asAppException(error, fallback: 'Google girisi mumkun olmadi.');
    }
  }

  @override
  Future<UserCredential> signInWithApple() async {
    if (kIsWeb) {
      try {
        final provider = OAuthProvider('apple.com');
        provider.addScope('email');
        provider.addScope('name');
        final credential = await _auth.signInWithPopup(provider);
        await _safeUpsertUserProfile(
          credential.user,
          provider: 'apple',
          isNewUser: credential.additionalUserInfo?.isNewUser ?? false,
        );
        return credential;
      } on FirebaseAuthException catch (error) {
        throw _mapAuthException(error);
      } catch (error) {
        throw asAppException(error, fallback: 'Apple girisi mumkun olmadi.');
      }
    }

    final available = await SignInWithApple.isAvailable();
    if (!available) {
      throw const AppException('Apple girisi bu platformada desteklenmir.');
    }
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );
    final idToken = appleCredential.identityToken;
    final authorizationCode = appleCredential.authorizationCode;
    if (idToken == null) {
      throw const AppException('Apple melumatlari natamam geldi.');
    }
    final oauthCredential = OAuthProvider('apple.com').credential(
      idToken: idToken,
      accessToken: authorizationCode,
    );
    try {
      final credential = await _auth.signInWithCredential(oauthCredential);
      await _safeUpsertUserProfile(
        credential.user,
        provider: 'apple',
        isNewUser: credential.additionalUserInfo?.isNewUser ?? false,
      );
      return credential;
    } on FirebaseAuthException catch (error) {
      throw _mapAuthException(error);
    } catch (error) {
      throw asAppException(error, fallback: 'Apple girisi mumkun olmadi.');
    }
  }

  @override
  Future<bool> isAppleSignInAvailable() => SignInWithApple.isAvailable();

  @override
  Future<void> signOut() => _auth.signOut();

  Future<void> _safeUpsertUserProfile(
    User? user, {
    required String provider,
    bool isNewUser = false,
  }) async {
    try {
      await _upsertUserProfile(
        user,
        provider: provider,
        isNewUser: isNewUser,
      );
    } on FirebaseException catch (error, stackTrace) {
      debugPrint('Profile sync failed: ${error.code} ${error.message}');
      debugPrintStack(stackTrace: stackTrace);
    } catch (error, stackTrace) {
      debugPrint('Profile sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _upsertUserProfile(
    User? user, {
    required String provider,
    bool isNewUser = false,
  }) async {
    if (user == null) return;

    final userRef = _firestore.collection('users').doc(user.uid);
    final existingSnapshot = await userRef.get();
    final existingData = existingSnapshot.data() ?? const <String, dynamic>{};

    final displayName =
        (user.displayName == null || user.displayName!.trim().isEmpty)
        ? _fallbackDisplayName(user.email)
        : user.displayName!.trim();

    final payload = <String, dynamic>{
      'uid': user.uid,
      'email': user.email ?? '',
      'displayName': displayName,
      'photoUrl': user.photoURL,
      'provider': provider,
      'lastLoginAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'favoritesCount': existingData['favoritesCount'] ?? 0,
      'reservationCount': existingData['reservationCount'] ?? 0,
      'reviewCount': existingData['reviewCount'] ?? 0,
      'role': _resolveRole(
        existingRole: existingData['role'] as String?,
        email: user.email,
      ),
      'isActive': true,
    };
    if (isNewUser) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }

    await userRef.set(
      payload,
      SetOptions(merge: true),
    );
    await NotificationService.instance.getToken();
  }

  String _fallbackDisplayName(String? email) {
    if (email == null || !email.contains('@')) {
      return 'User';
    }
    return email.split('@').first;
  }

  String _resolveRole({required String? existingRole, required String? email}) {
    final normalizedExisting = (existingRole ?? '').trim().toLowerCase();
    if (normalizedExisting == 'admin' || normalizedExisting == 'owner') {
      return normalizedExisting;
    }
    final normalizedEmail = (email ?? '').trim().toLowerCase();
    if (_adminEmails.contains(normalizedEmail)) {
      return 'admin';
    }
    if (_ownerEmails.contains(normalizedEmail)) {
      return 'owner';
    }
    return 'user';
  }

  AppException _mapAuthException(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return const AppException(
          'Email formati duzgun deyil.',
          code: 'invalid-email',
        );
      case 'invalid-credential':
        return const AppException(
          'Email ve ya sifre yanlisdir.',
          code: 'invalid-credential',
        );
      case 'wrong-password':
        return const AppException(
          'Sifre yanlisdir.',
          code: 'wrong-password',
        );
      case 'user-not-found':
        return const AppException(
          'Bu email ile hesab tapilmadi.',
          code: 'user-not-found',
        );
      case 'email-already-in-use':
        return const AppException(
          'Bu email artiq istifade olunur.',
          code: 'email-already-in-use',
        );
      case 'weak-password':
        return const AppException(
          'Sifre cox zeifdir. En azi 6 simvol daxil edin.',
          code: 'weak-password',
        );
      case 'operation-not-allowed':
        return const AppException(
          'Bu giris usulu aktiv deyil.',
          code: 'operation-not-allowed',
        );
      case 'network-request-failed':
        return const AppException(
          'Sebeke xetasi bas verdi. Interneti yoxlayin.',
          code: 'network-request-failed',
        );
      case 'too-many-requests':
        return const AppException(
          'Cox sayda cehd edildi. Bir az sonra yeniden yoxlayin.',
          code: 'too-many-requests',
        );
      case 'popup-blocked':
        return const AppException(
          'Popup bloklanib. Brauzerde popuplara icaze verin.',
          code: 'popup-blocked',
        );
      case 'popup-closed-by-user':
        return const AppException(
          'Apple giris penceresi baglandi.',
          code: 'popup-closed-by-user',
        );
      case 'unauthorized-domain':
        return const AppException(
          'Bu domen Firebase Authentication ucun icazeli deyil.',
          code: 'unauthorized-domain',
        );
      case 'web-context-cancelled':
        return const AppException(
          'Apple giris prosesi legv edildi.',
          code: 'web-context-cancelled',
        );
      default:
        return AppException(
          error.message ?? 'Autentifikasiya xetasi bas verdi.',
          code: error.code,
        );
    }
  }
}
