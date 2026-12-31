import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

/// Lets `sudo`, run by brew without a terminal, ask for the password in the
/// app. sudo runs the SUDO_ASKPASS helper at [helperPath], which connects to
/// a socket here and waits; the request is then [pending] until the app
/// calls [answer] or [cancel].
class Askpass extends ChangeNotifier {
  @visibleForTesting
  Askpass();

  Directory? _dir;
  ServerSocket? _server;
  String _token = '';
  final List<PasswordRequest> _requests = [];
  int? _lastSudo;
  bool _enabled = false;

  /// The helper's path, for SUDO_ASKPASS. Null before [start].
  String? get helperPath => _dir == null ? null : '${_dir!.path}/askpass.sh';

  /// What's waiting for a password now, if anything.
  PasswordRequest? get pending => _requests.firstOrNull;

  /// Starts listening. Returns null if it can't, and then sudo fails at
  /// once instead of asking.
  static Future<Askpass?> start() async {
    final askpass = Askpass();
    try {
      await askpass._listen();
      return askpass;
    } catch (e) {
      debugPrint('No password prompt for sudo: $e');
      await askpass.close();
      return null;
    }
  }

  Future<void> _listen() async {
    // createTemp makes the folder readable by this user alone. Its name is
    // short because a socket's path can't be over 104 bytes.
    final dir = _dir = await Directory.systemTemp.createTemp('hbx');
    final random = Random.secure();
    _token = [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    final socket = '${dir.path}/s';
    final server = _server = await ServerSocket.bind(
      InternetAddress(socket, type: InternetAddressType.unix),
      0,
    );
    server.listen(_onConnection);
    final helper = File(helperPath!);
    // $PPID is the sudo that asks: it runs the helper again if the password
    // was wrong. An empty answer means cancelled.
    await helper.writeAsString('''#!/bin/sh
password=\$(printf '%s %s\\n' '$_token' "\$PPID" | /usr/bin/nc -U '$socket') || exit 1
[ -n "\$password" ] || exit 1
printf '%s\\n' "\$password"
''');
    final chmod = await Process.run('/bin/chmod', ['700', helper.path]);
    if (chmod.exitCode != 0) throw Exception('chmod: ${chmod.stderr}');
  }

  void _onConnection(Socket socket) {
    // Writing to a helper that has gone fails here, not in answer().
    socket.done.ignore();
    PasswordRequest? request;
    socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          (line) {
            final parts = line.split(' ');
            final sudo = parts.length == 2 ? int.tryParse(parts[1]) : null;
            if (request != null ||
                sudo == null ||
                parts[0] != _token ||
                !_enabled) {
              socket.destroy();
              return;
            }
            request = PasswordRequest._(
              socket,
              wrongPassword: sudo == _lastSudo,
            );
            _lastSudo = sudo;
            _requests.add(request!);
            notifyListeners();
          },
          onError: (_) => socket.destroy(),
          cancelOnError: true,
        );
  }

  /// Requests are refused except between [allow] and [deny], so nothing
  /// can ask for the password while brew isn't running.
  void allow() => _enabled = true;

  void deny() {
    _enabled = false;
    _lastSudo = null;
    cancel();
  }

  /// Gives sudo the password.
  void answer(String password) => _finish(password);

  /// Tells every waiting sudo that there's no password, so it fails.
  void cancel() {
    while (_requests.isNotEmpty) {
      _finish(null);
    }
  }

  void _finish(String? password) {
    if (_requests.isEmpty) return;
    final socket = _requests.removeAt(0)._socket;
    if (password != null) socket.add(utf8.encode('$password\n'));
    // nc exits, and so does the helper, once the socket is closed.
    socket.flush().then(
      (_) => socket.destroy(),
      onError: (_) => socket.destroy(),
    );
    notifyListeners();
  }

  Future<void> close() async {
    deny();
    await _server?.close();
    await _dir?.delete(recursive: true);
  }
}

class PasswordRequest {
  PasswordRequest._(this._socket, {required this.wrongPassword});

  final Socket _socket;

  /// Whether sudo is asking again because the last password was wrong.
  final bool wrongPassword;
}
