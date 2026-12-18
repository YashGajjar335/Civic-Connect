import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/services/local_session_store.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalSessionStore.instance.resetForTesting();
  });

  group('LocalSessionStore', () {
    test('persists, restores, and clears authenticated LoginSession', () async {
      final store = LocalSessionStore.instance;
      expect(await store.getSession(), isNull);

      const session = LoginSession(
        token: 'tok-123',
        name: 'Om Patil',
        email: 'Om@Example.com',
      );
      await store.saveSession(session);

      final restored = await store.getSession();
      expect(restored?.token, 'tok-123');
      expect(restored?.name, 'Om Patil');
      expect(restored?.email, 'om@example.com');

      await store.clearSession();
      expect(await store.getSession(), isNull);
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
