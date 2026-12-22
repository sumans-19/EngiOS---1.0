import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_pty2/flutter_pty2.dart';
import 'package:xterm/xterm.dart';

/// Owns one native pseudo-terminal and its xterm emulator.
///
/// Keep this controller alive while switching between inline and floating
/// presentations so the shell process, working directory, and terminal buffer
/// remain intact.
class EngiOSTerminalController extends ChangeNotifier {
  final Terminal terminal = Terminal(maxLines: 10000);

  PtySession? _session;
  StreamSubscription<String>? _outputSubscription;
  bool _isStarting = false;
  bool _isClosed = false;
  String? _error;

  // Select the appropriate shell for the current operating system.
  String get shellExecutable =>
      Platform.isWindows ? 'powershell.exe' : '/bin/bash';

  String get shellName => Platform.isWindows ? 'PowerShell' : 'Bash';

  List<String> get shellArguments => Platform.isWindows ? ['-NoLogo'] : ['-l'];

  bool get isReady => _session != null;
  bool get isStarting => _isStarting;
  String? get error => _error;

  EngiOSTerminalController() {
    terminal.onOutput = _writeInput;
    terminal.onResize = (width, height, pixelWidth, pixelHeight) =>
        _resize(width, height);
    _start();
  }

  Future<void> _start() async {
    if (_isStarting || _session != null || _isClosed) return;

    _isStarting = true;
    _error = null;
    notifyListeners();

    try {
      final session = await _withoutRedirectedOutput(
        () => Pty.spawn(
          PtySpawnOptions(
            executable: shellExecutable,
            arguments: shellArguments,
            size: const PtySize(columns: 100, rows: 28),
          ),
        ),
      );

      if (_isClosed) {
        await session.close();
        return;
      }

      _session = session;
      // The view was laid out while the shell was still starting, so tell the
      // shell its real size now. Otherwise long lines wrap in the wrong place.
      _resize(terminal.viewWidth, terminal.viewHeight);
      _outputSubscription = utf8.decoder
          .bind(session.output)
          .listen(
            terminal.write,
            onError: (Object error) {
              _error = 'Terminal output error: $error';
              notifyListeners();
            },
            onDone: () {
              if (!_isClosed) {
                _error ??= 'The shell process has exited.';
                notifyListeners();
              }
            },
          );
    } catch (error) {
      _error = 'Unable to start $shellName: $error';
    } finally {
      _isStarting = false;
      if (!_isClosed) notifyListeners();
    }
  }

  Future<void> _writeInput(String data) async {
    final session = _session;
    if (session == null || _isClosed) return;

    try {
      await session.input.writeUtf8(data);
    } catch (error) {
      _error = 'Unable to write to the shell: $error';
      notifyListeners();
    }
  }

  void _resize(int width, int height) {
    final session = _session;
    if (session == null || _isClosed || width < 1 || height < 1) return;

    session.resize(PtySize(columns: width, rows: height));
  }

  Future<void> restart() async {
    await _stopSession();
    _isClosed = false;
    _error = null;
    await _start();
  }

  Future<void> _stopSession() async {
    await _outputSubscription?.cancel();
    _outputSubscription = null;

    final session = _session;
    _session = null;
    if (session != null) {
      await session.close();
    }
  }

  @override
  void dispose() {
    _isClosed = true;
    unawaited(_stopSession());
    super.dispose();
  }
}

/// Runs [spawn] while this app's own output handles are hidden from the new
/// process (Windows only).
///
/// `flutter run` redirects the app's output so it can print it. Windows hands
/// those redirected handles on to PowerShell, which then writes its prompt to
/// the `flutter run` console and leaves the EngiOS terminal empty. Clearing
/// them for the moment of the launch makes PowerShell use the terminal it was
/// given. They are put back straight after.
Future<T> _withoutRedirectedOutput<T>(Future<T> Function() spawn) async {
  if (!Platform.isWindows) return spawn();

  final kernel32 = DynamicLibrary.open('kernel32.dll');
  final getStdHandle = kernel32
      .lookupFunction<IntPtr Function(Uint32), int Function(int)>(
        'GetStdHandle',
      );
  final setStdHandle = kernel32
      .lookupFunction<Int32 Function(Uint32, IntPtr), int Function(int, int)>(
        'SetStdHandle',
      );

  // STD_INPUT_HANDLE (-10), STD_OUTPUT_HANDLE (-11), STD_ERROR_HANDLE (-12).
  const ids = [0xFFFFFFF6, 0xFFFFFFF5, 0xFFFFFFF4];
  final saved = [for (final id in ids) getStdHandle(id)];
  try {
    for (final id in ids) {
      setStdHandle(id, 0);
    }
    return await spawn();
  } finally {
    for (var i = 0; i < ids.length; i++) {
      setStdHandle(ids[i], saved[i]);
    }
  }
}
