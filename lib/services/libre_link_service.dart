import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../models/glucose_reading.dart';

/// LibreLinkUp / LibreView API regions. Pick the one your LLU app
/// account is registered under (same as APIUrl in the Python client).
enum LibreRegion { us, eu, de, fr, jp, ap, au, ca }

extension on LibreRegion {
  String get host {
    switch (this) {
      case LibreRegion.us:
        return 'api-us.libreview.io';
      case LibreRegion.eu:
        return 'api-eu.libreview.io';
      case LibreRegion.de:
        return 'api-de.libreview.io';
      case LibreRegion.fr:
        return 'api-fr.libreview.io';
      case LibreRegion.jp:
        return 'api-jp.libreview.io';
      case LibreRegion.ap:
        return 'api-ap.libreview.io';
      case LibreRegion.au:
        return 'api-au.libreview.io';
      case LibreRegion.ca:
        return 'api-ca.libreview.io';
    }
  }
}

class LibreAuthException implements Exception {
  final String message;
  LibreAuthException(this.message);
  @override
  String toString() => message;
}

class LibreLinkService {
  LibreLinkService({required this.region});

  final LibreRegion region;

  String? _token;
  String? _accountIdHash;

  bool get isAuthenticated => _token != null;

  Uri _uri(String path) => Uri.https(region.host, path);

  // Mirrors the exact headers used by the real `pylibrelinkup` client.
  // LibreView's API is strict about these — missing accept-encoding /
  // cache-control / connection, or a stale `version`, can cause it to
  // silently reject or redirect requests.
  Map<String, String> get _headers {
    final headers = <String, String>{
      'accept-encoding': 'gzip',
      'cache-control': 'no-cache',
      'connection': 'Keep-Alive',
      'content-type': 'application/json',
      'product': 'llu.android',
      'version': '4.16.0',
    };
    if (_token != null) headers['authorization'] = 'Bearer $_token';
    if (_accountIdHash != null) headers['account-id'] = _accountIdHash!;
    return headers;
  }

  /// Logs in and stores the bearer token + hashed account id needed
  /// for subsequent requests. Throws [LibreAuthException] on failure.
  Future<void> login(String email, String password) async {
    final response = await http.post(
      _uri('/llu/auth/login'),
      headers: _headers,
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode != 200) {
      throw LibreAuthException(
          'Login failed (HTTP ${response.statusCode}): ${response.body}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'];

    // The API may respond with a redirect telling us to use a different
    // regional host instead of an actual login payload.
    if (data is Map<String, dynamic> && data['redirect'] == true) {
      final correctRegion = data['region'] as String?;
      throw LibreAuthException(
          'Wrong region selected. Your account belongs to region "$correctRegion" — pick that in the region dropdown and try again.');
    }

    final stepType = (data is Map<String, dynamic>)
        ? ((data['step'] as Map<String, dynamic>?)?['type'] as String?)
        : null;
    if (stepType == 'tou') {
      throw LibreAuthException(
          'Your account needs to accept updated Terms of Use. Open the official LibreLinkUp app once, accept the terms, then try again here.');
    }
    if (stepType == 'pp') {
      throw LibreAuthException(
          'Your account needs to accept an updated Privacy Policy. Open the official LibreLinkUp app once, accept it, then try again here.');
    }
    if (stepType == 'verifyEmail') {
      throw LibreAuthException(
          'Your account email needs to be verified. Check your inbox, verify, then try again here.');
    }

    if (data is! Map<String, dynamic> || data['authTicket'] == null) {
      throw LibreAuthException(
          'Login rejected by server. Response: ${response.body}');
    }

    final authTicket = data['authTicket'] as Map<String, dynamic>;
    final user = data['user'] as Map<String, dynamic>;

    _token = authTicket['token'] as String;
    final userId = user['id'] as String;
    _accountIdHash = sha256.convert(utf8.encode(userId)).toString();
  }

  /// Returns the list of patients/sensors connected to this account.
  Future<List<LibrePatient>> getConnections() async {
    _requireAuth();
    final response = await http.get(_uri('/llu/connections'), headers: _headers);

    if (response.statusCode != 200) {
      throw LibreAuthException(
          'Failed to fetch connections (HTTP ${response.statusCode}): ${response.body}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as List<dynamic>;
    return data
        .map((e) => LibrePatient.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns ~12 hours of glucose history for a patient, matching
  /// what the app's recent-history graph shows.
  Future<List<GlucoseReading>> getGraph(String patientId) async {
    _requireAuth();
    final response =
        await http.get(_uri('/llu/connections/$patientId/graph'), headers: _headers);

    if (response.statusCode != 200) {
      throw LibreAuthException(
          'Failed to fetch graph data (HTTP ${response.statusCode}): ${response.body}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>;
    final graphData = data['graphData'] as List<dynamic>;

    return graphData
        .map((e) => GlucoseReading.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void _requireAuth() {
    if (_token == null) {
      throw LibreAuthException('Not authenticated. Call login() first.');
    }
  }
}
