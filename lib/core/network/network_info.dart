// lib/core/network/network_info.dart

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'red_dispositivo.dart';

abstract class NetworkInfo {
  Future<bool> get isConnected;
}

/// Comprueba la conexión contra el sitio de la propia app, no contra páginas
/// ajenas. Un "sí" vale [vigencia] para no repetir la consulta por cada foto o
/// guardado; un "no" nunca se recuerda, así el reintento siempre comprueba.
class NetworkInfoImpl implements NetworkInfo {
  static const Duration vigencia = Duration(seconds: 30);
  static const Duration _limite = Duration(seconds: 6);
  static const String _sitio = 'https://aquaspot-postventa.web.app';

  final Future<void> Function() _consultar;
  final bool Function() _sinRed;
  final DateTime Function() _ahora;

  DateTime? _ultimoSi;
  Future<bool>? _enCurso;

  NetworkInfoImpl({
    required Future<void> Function() consultar,
    bool Function() sinRedDispositivo = sinRed,
    DateTime Function() ahora = DateTime.now,
  })  : _consultar = consultar,
        _sinRed = sinRedDispositivo,
        _ahora = ahora;

  factory NetworkInfoImpl.conDio(Dio dio) => NetworkInfoImpl(consultar: () {
        final base = kIsWeb ? Uri.base : Uri.parse(_sitio);
        final marca = DateTime.now().millisecondsSinceEpoch;
        // Cualquier respuesta, incluso un error del sitio, prueba que hay red.
        return dio.headUri<void>(
          base.resolve('/version.json?t=$marca'),
          options: Options(validateStatus: (_) => true),
        );
      });

  @override
  Future<bool> get isConnected {
    if (_sinRed()) {
      _ultimoSi = null;
      return Future.value(false);
    }
    final ultimo = _ultimoSi;
    if (ultimo != null && _ahora().difference(ultimo) < vigencia) return Future.value(true);
    return _enCurso ??= _comprobar().whenComplete(() => _enCurso = null);
  }

  Future<bool> _comprobar() async {
    try {
      await _consultar().timeout(_limite);
      _ultimoSi = _ahora();
      return true;
    } catch (_) {
      return false;
    }
  }
}
