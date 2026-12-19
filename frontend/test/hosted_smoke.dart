import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Hosted API serves Flutter issue data without overrides', () async {
    expect(Uri.parse(AuthSession.baseUrl).scheme, 'https');
    final client = AuthSession.client();
    final meta = await client.get('/meta/categories');
    expect(meta.data['data']['categories'], isNotEmpty);
    final result = await client.get('/issues?limit=1');
    final issues = result.data['data']['issues'] as List;
    if (issues.isNotEmpty) {
      final id = issues.first['id'] as String;
      expect((await ExploreRepo(client).detail(id)).id, id);
    }
  });
}
