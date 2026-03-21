/// Servicio de Google Roads API
///
/// Responsabilidades:
/// - Ajustar posición GPS a la carretera más cercana (snap to road)
/// - Mejorar precisión de navegación en campo
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';

class GoogleRoadsService {
  final String apiKey;
  final http.Client _httpClient;

  static const String _snapUrl =
      'https://roads.googleapis.com/v1/snapToRoads';

  GoogleRoadsService({
    required this.apiKey,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Ajusta una posición GPS a la carretera más cercana.
  ///
  /// [lastPosition] — posición GPS anterior. Cuando se proporciona, se envían
  /// dos puntos a la API (lastPosition → position), lo que le da contexto
  /// direccional: puede distinguir entre vías paralelas de sentido contrario
  /// porque el bearing del segmento indica hacia dónde se mueve el usuario.
  /// Sin lastPosition la API solo ve geometría y puede snapear al carril opuesto.
  ///
  /// Retorna la posición ajustada, o null si la API falla (usar GPS crudo como fallback).
  /// Timeout de 3 segundos para no bloquear la navegación.
  Future<LatLng?> snapToRoad(LatLng position, {LatLng? lastPosition}) async {
    try {
      // Con dos puntos la API infiere la dirección de movimiento y
      // snapa al segmento cuyo bearing coincide con el vector lastPosition→position.
      final path = lastPosition != null
          ? '${lastPosition.latitude},${lastPosition.longitude}'
            '|${position.latitude},${position.longitude}'
          : '${position.latitude},${position.longitude}';

      final uri = Uri.parse(_snapUrl).replace(queryParameters: {
        'path': path,
        'interpolate': 'false',
        'key': apiKey,
      });

      final response = await _httpClient
          .get(uri)
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final snappedPoints = json['snappedPoints'] as List<dynamic>?;
        if (snappedPoints != null && snappedPoints.isNotEmpty) {
          // Con path de 2 puntos la API retorna 2 snapped points.
          // El ÚLTIMO corresponde a la posición actual del usuario.
          final loc =
              snappedPoints.last['location'] as Map<String, dynamic>;
          return LatLng(
            (loc['latitude'] as num).toDouble(),
            (loc['longitude'] as num).toDouble(),
          );
        }
      }
      return null;
    } catch (e) {
      debugPrint('Roads API snap error (usando GPS crudo): $e');
      return null;
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
