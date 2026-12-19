import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/models/auth_user_model.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/local_session_store.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalSessionStore.instance.resetForTesting();
  });

  group('LocalSessionStore', () {
    test('persists, restores, and clears complete LoginSession and AuthUserModel', () async {
      final store = LocalSessionStore.instance;
      expect(await store.getSession(), isNull);
      expect(store.isLoggedIn, isFalse);

      final createdAt = DateTime.utc(2026, 12, 19, 7, 34, 51, 354);
      final session = LoginSession(
        token: 'tok-123',
        name: 'Om Patil',
        email: 'Om@Example.com',
        user: AuthUserModel(
          id: '6b26339b9d4ac01f185033e3',
          name: 'Om Patil',
          email: 'Om@Example.com',
          role: 'citizen',
          assuranceTier: 'demo',
          status: 'active',
          createdAt: createdAt,
        ),
      );
      await store.saveSession(session);
      expect(store.isLoggedIn, isTrue);
      expect(await store.readIsLoggedIn(), isTrue);

      final restored = await store.getSession();
      expect(restored?.token, 'tok-123');
      expect(restored?.name, 'Om Patil');
      expect(restored?.email, 'om@example.com');
      expect(restored?.id, '6b26339b9d4ac01f185033e3');
      expect(restored?.role, 'citizen');
      expect(restored?.assuranceTier, 'demo');
      expect(restored?.status, 'active');
      expect(restored?.createdAt, createdAt);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('civic_connect.is_logged_in'), isTrue);
      expect(prefs.getString('civic_connect.user_profile'), contains('citizen'));

      await store.clearSession();
      expect(store.isLoggedIn, isFalse);
      expect(await store.getSession(), isNull);
      expect(prefs.getBool('civic_connect.is_logged_in'), isNull);
    });

    test('persists and restores selected Explore location per logged-in user', () async {
      final store = LocalSessionStore.instance;
      const location = LocationOption(
        id: 'ahmedabad-navrangpura',
        name: 'Navrangpura, Ahmedabad',
        subtitle: 'University & CG Road Corridor, Ahmedabad',
        latitude: 23.0365,
        longitude: 72.5611,
      );

      await store.saveExploreLocation(
        userEmail: 'om@example.com',
        location: location,
      );

      final restored = await store.getExploreLocation(
        userEmail: 'OM@example.com',
      );
      expect(restored, location);

      expect(
        await store.getExploreLocation(userEmail: 'other@example.com'),
        isNull,
      );
    });
  });
}
