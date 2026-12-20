import 'dart:io';
import 'dart:convert';
import 'package:civic_connect/screens/auth/report/models/report_models.dart';
import 'package:civic_connect/screens/auth/report/repo/report_repo.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/screens/auth/alerts/repo/alerts_repo.dart';
import 'package:civic_connect/screens/auth/saved/repo/saved_repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:civic_connect/screens/non_auth/login/repo/login_repo.dart';
import 'package:civic_connect/screens/non_auth/register/repo/register_repo.dart';
import 'package:civic_connect/screens/non_auth/change_password/repo/change_password_repo.dart';
import 'package:civic_connect/services/auth_session.dart';
import 'package:civic_connect/services/local_session_store.dart';
import 'package:civic_connect/utils/api/api_exceptions.dart';

void main() {
  test('Flutter repositories against Express and MongoDB', () async {
    expect(
      Uri.parse(AuthSession.baseUrl).host,
      isIn(['127.0.0.1', 'localhost']),
    );
    const email = 'asha@example.org';
    const password = 'Live@1234';
    const next = 'Next@1234';
    final api = AuthSession.client();
    final login = LoginRepo(api);
    final verified = await RegisterRepo(
      api,
    ).register(fullName: 'Asha Patel', email: email, password: password);
    expect(verified.token, isNotEmpty);
    expect(verified.name, 'Asha Patel');
    await LocalSessionStore.instance.saveSession(verified);
    expect((await AuthSession.restore())?.email, email);
    await AuthSession.signOut();
    expect(await AuthSession.restore(), isNull);
    final active = await login.login(email: email, password: password);
    await LocalSessionStore.instance.saveSession(active);
    final observer = await RegisterRepo(api).register(
      fullName: 'Second Resident',
      email: 'second@example.org',
      password: password,
    );
    final other = AuthSession.client(token: observer.token);
    final saved = SavedRepo(other);
    await other.patch(
      '/users/me/alert-settings',
      body: {'latitude': 23, 'longitude': 72.5},
    );
    final place = (await saved.addAlertPlace(
      const SavedAlertPlace(
        id: '',
        label: 'Home',
        areaSubtitle: 'Test point',
        latitude: 23.0,
        longitude: 72.5,
      ),
    )).single;
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/photo.png');
    await file.writeAsBytes(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      ),
    );
    final report = await ReportRepo(api).submitIssue(
      category: ReportIssueCategory.pothole,
      title: 'Test road',
      description: 'Broken road',
      location: const ReportLocationSelection(
        latitude: 23,
        longitude: 72.5,
        label: 'Test point',
      ),
      photo: CapturedIssuePhoto(path: file.path, name: 'photo.png'),
    );
    final explore = ExploreRepo(other);
    final issue = (await explore.fetchIssues(
      latitude: 23,
      longitude: 72.5,
    )).single;
    expect(issue.code, report.code);
    expect(issue.imageUrl, contains('/uploads/'));
    expect(issue.history.single.title, 'Reported');
    expect((await explore.toggleBookmark(issue)).isSaved, true);
    final reports = ReportRepo(other);
    const closePin = ReportLocationSelection(
      latitude: 23.0004,
      longitude: 72.5,
      label: 'Around the corner',
    );
    final match = (await reports.nearby(closePin)).single;
    expect(match.id, issue.id);
    expect(match.distanceMeters, inInclusiveRange(40, 50));
    expect(
      await reports.nearby(
        const ReportLocationSelection(
          latitude: 23.002,
          longitude: 72.5,
          label: 'Further away',
        ),
      ),
      isEmpty,
    );
    await reports.supportExisting(match.id);
    await reports.supportExisting(match.id);
    final supported = (await reports.nearby(closePin)).single;
    expect(supported.isSupported, true);
    expect(supported.supporterCount, 1);
    expect((await saved.fetchFollowedIssues()).single.id, issue.id);
    final inbox = AlertsRepo(other);
    final alert = (await inbox.fetchAlerts()).single;
    expect(alert.issueId, issue.id);
    await inbox.read(alert.id);
    expect((await inbox.fetchAlerts()).single.isRead, true);
    expect(issue.voting?['eligible'], true);
    expect(issue.voting?['required'], 1);
    final voted = await explore.update(issue, {
      'answer': 'present',
      'round': issue.round,
    }, officer: false);
    expect(voted.confirmedCount, 1);
    for (final answer in ['absent', 'resolved', 'unsure', 'present']) {
      final changed = await explore.update(issue, {
        'answer': answer,
        'round': issue.round,
      }, officer: false);
      expect(changed.voting?['total'], 1);
      expect(changed.observation, answer);
    }
    await explore.addEntry(
      issue.id,
      'Photo update',
      issue.imageUrl,
      update: true,
    );
    await explore.addEntry(
      issue.id,
      'Still blocked',
      issue.imageUrl,
      update: false,
    );
    await explore.rate(issue.id, {'movement', 'life'});
    final discussion = await explore.community(issue.id, 'newest', 1);
    expect(discussion['impact']['percentages']['life'], 100);
    final comment = discussion['comments'].single;
    await explore.react(issue.id, comment['id'], like: true);
    expect(
      (await explore.community(
        issue.id,
        'oldest',
        1,
      ))['comments'].single['likes'],
      1,
    );
    await explore.react(issue.id, comment['id']);
    expect(
      (await explore.detail(issue.id)).history.first.title,
      'Resident update',
    );
    final closed = await explore.detail('CC-99001');
    final reopened = await explore.update(closed, {
      'reopen': true,
      'round': closed.round,
      'note': 'The road is damaged again.',
    }, officer: false);
    expect(reopened.id, closed.id);
    expect(reopened.voting?['reopens'], 1);
    expect(reopened.history.first.title, 'Reopened');
    expect(reopened.history.last.title, 'Resolved');
    await saved.unfollow(issue.id);
    expect(await saved.fetchFollowedIssues(), isEmpty);
    expect(await saved.removeAlertPlace(place.id), isEmpty);
    await ChangePasswordRepo(
      api,
    ).changePassword(currentPassword: password, newPassword: next);
    expect(await AuthSession.restore(), isNull);
    await expectLater(
      login.login(email: email, password: password),
      throwsA(isA<UnauthorizedException>()),
    );
    expect((await login.login(email: email, password: next)).email, email);
  });
}
