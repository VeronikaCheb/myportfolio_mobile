import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportfolio_mobile/models/experience.dart';
import 'package:myportfolio_mobile/services/api_client.dart';
import 'package:myportfolio_mobile/services/auth_state.dart';

void main() {
  final sample = {
    'id': '123',
    'title': 'Internship',
    'description': 'Software development',
    'category': 'internship',
    'thumbnail': null,
    'ended_at': null,
    'star_count': 2,
    'is_starred': false,
    'starred_by_names': 'alice, bob',
  };
  const experience = Experience(
    title: 'Internship',
    description: 'Software development',
    category: 'internship',
  );

  test('Public GET decodes experience list', () async {
    final api = ApiClient(client: MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/experiences/');
      expect(request.headers['authorization'], isNull);
      return http.Response(jsonEncode([sample]), 200);
    }));
    final result = await api.getExperiences();
    expect(result.single.title, 'Internship');
    expect(result.single.starCount, 2);
  });

  test('POST sends token and excludes read-only fields', () async {
    final api = ApiClient(client: MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/experiences/');
      expect(request.headers['authorization'], 'Token test-token');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['title'], 'Internship');
      expect(body.containsKey('id'), isFalse);
      expect(body.containsKey('star_count'), isFalse);
      return http.Response(jsonEncode(sample), 201);
    }));
    expect((await api.createExperience(experience, token: 'test-token')).id, '123');
  });

  test('Invalid token throws 401 and logout clears local state', () async {
    final api = ApiClient(client: MockClient((request) async {
      return http.Response('{"detail":"Invalid token."}', 401);
    }));
    final auth = AuthState(api, initialToken: 'expired');
    await expectLater(
      api.createExperience(experience, token: 'expired'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
    );
    await auth.logout();
    expect(auth.isLoggedIn, isFalse);
    auth.dispose();
  });
}
