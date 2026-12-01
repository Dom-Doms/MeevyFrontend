import 'dart:convert';

import 'package:stomp_dart_client/stomp_dart_client.dart';

import '../../../auth/data/repositories/auth_repository.dart';


/*
 * Riceve le notifiche dei Pomodoro condivisi.
 *
 * Le notifiche non contengono il timer completo:
 * segnalano soltanto quale sessione è cambiata.
 *
 * Lo stato autorevole viene recuperato tramite REST.
 */
class PomodoroSocketService {
  final AuthRepository _authRepository;
  final String _webSocketUrl;

  StompClient? _client;
  bool _stopped = true;

  void Function(int groupId, int eventId)? _onNotification;
  void Function()? _onConnected;
  void Function(bool connected)? _onConnectionChanged;

  PomodoroSocketService({
    required AuthRepository authRepository,
    required String apiBaseUrl,
  }) : _authRepository = authRepository,
       _webSocketUrl = _buildWebSocketUrl(apiBaseUrl);

  bool get isConnected => !_stopped && (_client?.connected ?? false);

  /*
   * Utilizza lo stesso endpoint WebSocket
   * già configurato per la chat.
   */
  static String _buildWebSocketUrl(String apiBaseUrl) {
    final uri = Uri.tryParse(apiBaseUrl.trim());

    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw StateError('API_BASE_URL non valida.');
    }

    return uri
        .replace(
          scheme: uri.scheme == 'https' ? 'wss' : 'ws',
          path: '/ws/chat',
          query: '',
          fragment: '',
        )
        .toString();
  }

  void connect({
    required void Function(int groupId, int eventId) onNotification,
    required void Function() onConnected,
    required void Function(bool connected) onConnectionChanged,
  }) {
    disconnect();

    _stopped = false;
    _onNotification = onNotification;
    _onConnected = onConnected;
    _onConnectionChanged = onConnectionChanged;

    _authRepository.addListener(_onAuthChanged);

    final connectHeaders = <String, String>{};

    final client = StompClient(
      config: StompConfig(
        url: _webSocketUrl,
        reconnectDelay: const Duration(seconds: 5),
        connectionTimeout: const Duration(seconds: 10),
        stompConnectHeaders: connectHeaders,

        /*
         * Rinnova il JWT prima del CONNECT STOMP.
         * Non utilizza mai il refresh token
         * direttamente sul WebSocket.
         */
        beforeConnect: () async {
          if (_stopped) {
            throw StateError('Connessione chiusa.');
          }

          final valid = await _authRepository.ensureValidAccessToken();

          final token = _authRepository.accessToken;

          if (_stopped || !valid || token == null) {
            throw StateError('Utente non autenticato.');
          }

          connectHeaders['Authorization'] = 'Bearer $token';
        },

        onConnect: (_) {
          if (_stopped) return;

          _client?.subscribe(
            destination: '/user/queue/group-pomodoro-notifications',
            callback: _handleNotification,
          );

          _onConnectionChanged?.call(true);

          // Dopo ogni riconnessione recuperiamo anche
          // le modifiche eventualmente perse.
          _onConnected?.call();
        },

        onDisconnect: (_) {
          if (!_stopped) {
            _onConnectionChanged?.call(false);
          }
        },

        onWebSocketError: (_) {
          if (!_stopped) {
            _onConnectionChanged?.call(false);
          }
        },

        onStompError: (_) {
          if (!_stopped) {
            _onConnectionChanged?.call(false);
          }
        },
      ),
    );

    _client = client;
    client.activate();
  }

  /*
   * Il backend invia StateChanged con
   * groupId ed eventId.
   */
  void _handleNotification(StompFrame frame) {
    if (_stopped || frame.body == null) return;

    try {
      final decoded = jsonDecode(frame.body!);

      if (decoded is! Map<String, dynamic>) return;

      final groupId = decoded['groupId'];
      final eventId = decoded['eventId'];

      if (groupId is int && eventId is int) {
        _onNotification?.call(groupId, eventId);
      }
    } on FormatException {
      // Ignora notifiche non valide.
    }
  }

  void _onAuthChanged() {
    if (!_authRepository.isAuthenticated) {
      disconnect();
    }
  }

  void disconnect() {
    _stopped = true;

    _authRepository.removeListener(_onAuthChanged);

    final client = _client;
    _client = null;

    client?.deactivate();

    _onNotification = null;
    _onConnected = null;
    _onConnectionChanged = null;
  }

  void dispose() {
    disconnect();
  }
}
