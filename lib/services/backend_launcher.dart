import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class BackendLauncher {
  static final BackendLauncher _instance = BackendLauncher._internal();
  factory BackendLauncher() => _instance;
  BackendLauncher._internal();

  static const String _kIsMaster = 'is_master_device';
  static const String _kBackendPath = 'backend_exe_path';

  Process? _backendProcess;
  bool _isRunning = false;
  final List<String> _logs = [];

  bool get isRunning => _isRunning;
  List<String> get logs => List.unmodifiable(_logs);

  static Future<bool> isMasterDevice() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kIsMaster) ?? false;
  }

  static Future<void> setMasterDevice(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsMaster, value);
  }

  static Future<String?> getBackendPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kBackendPath);
  }

  static Future<void> setBackendPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBackendPath, path);
  }

  Future<bool> _isServerAlreadyRunning() async {
    try {
      final res = await http
          .get(Uri.parse('http://localhost:8080/api/projects'))
          .timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> _writeEnvFile(String projectDir) async {
    final sqlConfig = await AppConfig.getSqlConfig();
    final sep = Platform.pathSeparator;
    final envFile = File('$projectDir$sep.env');

    final lines = <String>[
      'MSSQL_HOST=${sqlConfig['host']}',
      'MSSQL_PORT=${sqlConfig['port']}',
      'MSSQL_USER=${sqlConfig['user']}',
      'MSSQL_PASSWORD=${sqlConfig['password']}',
      'MSSQL_DATABASE=${sqlConfig['database']}',
      'MSSQL_TRUSTED=${sqlConfig['trusted']}',
      'PORT=8080',
      'SESSION_SECRET=oms-secret-key-2024',
    ];

    await envFile.writeAsString(lines.join('\n'));
    _log('.env file written to $projectDir');
  }

  Future<bool> startBackend() async {
    if (kIsWeb || _isRunning) return _isRunning;

    final alreadyRunning = await _isServerAlreadyRunning();
    if (alreadyRunning) {
      _log('Server already running on port 8080 — skipping launch');
      _isRunning = true;
      return true;
    }

    var backendPath = await getBackendPath();
    if (backendPath == null || backendPath.isEmpty) {
      _log('ERROR: Backend path not configured');
      return false;
    }
    backendPath = backendPath.replaceAll('"', '').replaceAll("'", '').trim();

    final isExeFile = backendPath.toLowerCase().endsWith('.exe');

    String projectDir;
    String entryFile;

    if (isExeFile) {
      final exeFile = File(backendPath);
      if (!exeFile.existsSync()) {
        _log('ERROR: .exe file not found: $backendPath');
        return false;
      }
      projectDir = exeFile.parent.path;
      entryFile = backendPath;
    } else {
      final resolvedDir = _findProjectRoot(backendPath);
      if (resolvedDir != null) {
        projectDir = resolvedDir;
        entryFile = _findEntryFile(projectDir);
      } else {
        _log('ERROR: Path not found or no package.json: $backendPath');
        return false;
      }
    }

    try {
      await _writeEnvFile(projectDir);

      if (!isExeFile) {
        final distEntry = File('$projectDir${Platform.pathSeparator}dist${Platform.pathSeparator}index.mjs');
        final needsBuild = !await distEntry.exists();

        if (needsBuild) {
          _log('Building backend first (npm run build)...');

          final nodeModules = Directory('$projectDir${Platform.pathSeparator}node_modules');
          if (!await nodeModules.exists()) {
            _log('node_modules not found — running npm install...');
            final installResult = await Process.run(
              _getNpmCmd(),
              ['install'],
              workingDirectory: projectDir,
            );
            if (installResult.exitCode != 0) {
              _log('npm install failed: ${installResult.stderr}');
              return false;
            }
            _log('npm install complete.');
          }

          final buildResult = await Process.run(
            _getNpmCmd(),
            ['run', 'build'],
            workingDirectory: projectDir,
            environment: {
              ...Platform.environment,
              'PORT': '8080',
            },
          );
          if (buildResult.exitCode != 0) {
            _log('Build failed: ${buildResult.stderr}');
            return false;
          }
          _log('Build complete!');
        }

        if (await distEntry.exists()) {
          entryFile = distEntry.path;
        }
      }

      _log('Starting backend server from: $entryFile');

      final ext = entryFile.toLowerCase();
      String executable;
      List<String> args;

      if (ext.endsWith('.exe')) {
        executable = entryFile;
        args = [];
      } else if (ext.endsWith('.mjs') || ext.endsWith('.js')) {
        executable = 'node';
        args = ['--enable-source-maps', entryFile];
      } else {
        executable = entryFile;
        args = [];
      }

      _backendProcess = await Process.start(
        executable,
        args,
        workingDirectory: projectDir,
        environment: {
          ...Platform.environment,
          'PORT': '8080',
        },
        mode: ProcessStartMode.normal,
      );

      _isRunning = true;
      _log('Backend started (PID: ${_backendProcess!.pid})');

      _backendProcess!.stdout.transform(const SystemEncoding().decoder).listen((line) {
        _log('[Backend] $line');
      });

      _backendProcess!.stderr.transform(const SystemEncoding().decoder).listen((line) {
        _log('[Backend ERR] $line');
      });

      _backendProcess!.exitCode.then((code) {
        _isRunning = false;
        _log('Backend stopped (exit code: $code)');
      });

      for (var i = 0; i < 10; i++) {
        await Future.delayed(const Duration(seconds: 1));
        if (!_isRunning) {
          _log('Backend process exited prematurely');
          return false;
        }
        final alive = await _isServerAlreadyRunning();
        if (alive) {
          _log('Server confirmed running on port 8080');
          return true;
        }
      }

      return _isRunning;
    } catch (e) {
      _log('Failed to start backend: $e');
      _isRunning = false;
      return false;
    }
  }

  String? _findProjectRoot(String inputPath) {
    final sep = Platform.pathSeparator;

    if (Directory(inputPath).existsSync()) {
      if (File('$inputPath${sep}package.json').existsSync()) {
        return inputPath;
      }
      final parent = Directory(inputPath).parent.path;
      if (File('$parent${sep}package.json').existsSync()) {
        return parent;
      }
      return inputPath;
    }

    if (File(inputPath).existsSync()) {
      var dir = File(inputPath).parent.path;
      for (var i = 0; i < 5; i++) {
        if (File('$dir${sep}package.json').existsSync()) {
          return dir;
        }
        final parentDir = Directory(dir).parent.path;
        if (parentDir == dir) break;
        dir = parentDir;
      }
      return File(inputPath).parent.path;
    }

    return null;
  }

  String _findEntryFile(String projectDir) {
    final sep = Platform.pathSeparator;
    final candidates = [
      '$projectDir${sep}dist${sep}index.mjs',
      '$projectDir${sep}dist${sep}index.js',
      '$projectDir${sep}src${sep}index.ts',
      '$projectDir${sep}index.mjs',
      '$projectDir${sep}index.js',
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return '$projectDir${sep}dist${sep}index.mjs';
  }

  String _getNpmCmd() {
    return Platform.isWindows ? 'npm.cmd' : 'npm';
  }

  Future<void> stopBackend() async {
    if (_backendProcess != null) {
      _log('Stopping backend...');
      if (Platform.isWindows) {
        Process.runSync('taskkill', ['/F', '/T', '/PID', '${_backendProcess!.pid}']);
      } else {
        _backendProcess!.kill(ProcessSignal.sigterm);
        await Future.delayed(const Duration(seconds: 2));
        if (_isRunning) {
          _backendProcess!.kill(ProcessSignal.sigkill);
        }
      }
      _backendProcess = null;
      _isRunning = false;
      _log('Backend stopped');
    }
  }

  void _log(String msg) {
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    final entry = '[$timestamp] $msg';
    _logs.add(entry);
    if (_logs.length > 500) _logs.removeAt(0);
    debugPrint(entry);
  }
}
