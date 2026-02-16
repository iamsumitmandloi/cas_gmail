import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/gmail/v1.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:googleapis_auth/googleapis_auth.dart';

class GoogleAuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', GmailApi.gmailReadonlyScope],
  );

  GoogleSignInAccount? _currentUser;
  AuthClient? _authenticatedClient;

  // Notifier for the authenticated client to fix race conditions
  final ValueNotifier<AuthClient?> authClientNotifier = ValueNotifier(null);

  // Stream to listen to auth changes
  Stream<GoogleSignInAccount?> get onCurrentUserChanged =>
      _googleSignIn.onCurrentUserChanged;

  GoogleSignInAccount? get currentUser => _currentUser;

  Future<void> init() async {
    _googleSignIn.onCurrentUserChanged.listen((
      GoogleSignInAccount? account,
    ) async {
      _currentUser = account;
      if (_currentUser != null) {
        // Create an authenticated client
        try {
          final client = await _googleSignIn.authenticatedClient();
          _authenticatedClient = client;
          authClientNotifier.value = client;
          print('[AuthService] Authenticated client created successfully.');
        } catch (e) {
          print('[AuthService] Error creating authenticated client: $e');
          _authenticatedClient = null;
          authClientNotifier.value = null;
        }
      } else {
        _authenticatedClient = null;
        authClientNotifier.value = null;
      }
    });

    // Attempt silent sign-in
    await _googleSignIn.signInSilently();
  }

  Future<GoogleSignInAccount?> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      // The listener above will handle client creation
      return account;
    } catch (error) {
      print('Sign in failed: $error');
      return null;
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.disconnect();
    // Listener will handle clearing client
  }

  AuthClient? get authenticatedClient => _authenticatedClient;
}
