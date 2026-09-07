import "package:flutter/foundation.dart";
import "package:latlong2/latlong.dart";
import "package:geolocator/geolocator.dart";
import "package:http/http.dart" as http;
import "dart:convert";
import "package:prototipo/Paradas.dart";
import "dart:math";
import "package:flutter/material.dart";

class MapViewModel extends ChangeNotifier {
  static const String baseUrl =
      "http://localhost/api_prototipo";

  static const LatLng defaultLocation =
      LatLng(-30.9179, -55.5469);

  // ============================================================
  // UBICACIÓN DEL USUARIO
  // ============================================================

  LatLng? _userLocation;

  LatLng? get ubicacionUsuario => _userLocation;

  // ============================================================
  // PARADAS
  // ============================================================

  List<Paradas> _paradas = [];

  List<Paradas> get paradas => _paradas;

  // ============================================================
  // RUTA MOSTRADA EN EL MAPA
  // ============================================================

  List<LatLng> _puntosRuta = [];

  List<LatLng> get puntosRuta => _puntosRuta;

  // ============================================================
  // HORARIOS
  // ============================================================

  List<Map<String, dynamic>> _horarios = [];

  List<Map<String, dynamic>> get horarios => _horarios;

  // ============================================================
  // COLOR DE LA RUTA
  // ============================================================

  Color _colorRuta = Colors.blue;

  Color get colorRuta => _colorRuta;

  // ============================================================
  // LOADING
  // ============================================================

  bool _loading = false;

  bool get loading => _loading;

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  // ============================================================
  // UBICACIÓN
  // ============================================================

  void setUbicacion(
    LatLng ubicacion,
  ) {
    _userLocation = ubicacion;
    notifyListeners();
  }

  Future<void> obtenerUbicacion() async {
    _setLoading(true);

    try {
      final Position position =
          await Geolocator.getCurrentPosition();

      _userLocation = LatLng(
        position.latitude,
        position.longitude,
      );
    } catch (e) {
      debugPrint(
        "Error ubicación: $e",
      );
    } finally {
      _setLoading(false);
    }

    notifyListeners();
  }

  // ============================================================
  // OBTENER PARADAS
  // ============================================================

Future<void> obtenerParadas() async {
  try {
    final url = Uri.parse(
      "$baseUrl/obtener_parada.php",
    );

    debugPrint("========================================");
    debugPrint("CARGANDO PARADAS");
    debugPrint("URL: $url");
    debugPrint("========================================");

    final response = await http.get(url);

    debugPrint("STATUS CODE: ${response.statusCode}");
    debugPrint("BODY: ${response.body}");

    if (response.statusCode != 200) {
      debugPrint(
        "ERROR HTTP: ${response.statusCode}",
      );
      return;
    }

    final data = jsonDecode(response.body);

    debugPrint(
      "SUCCESS: ${data['success']}",
    );

    final lista = data['paradas'];

    if (lista == null) {
      debugPrint("ERROR: 'paradas' es NULL");
      return;
    }

    debugPrint(
      "CANTIDAD RECIBIDA: ${lista.length}",
    );

    final nuevasParadas = <Paradas>[];

    for (final item in lista) {
      try {
        final parada = Paradas.fromJson(
          Map<String, dynamic>.from(item),
        );

        debugPrint(
          "PARADA RECIBIDA: "
          "ID=${parada.id} "
          "NOMBRE=${parada.nombre} "
          "LAT=${parada.latitud} "
          "LNG=${parada.longitud}",
        );

        nuevasParadas.add(parada);
      } catch (e) {
        debugPrint(
          "ERROR CON PARADA: $item",
        );
        debugPrint(
          "ERROR: $e",
        );
      }
    }

    _paradas = nuevasParadas;

    debugPrint(
      "TOTAL PARADAS EN VIEWMODEL: ${_paradas.length}",
    );

    notifyListeners();

  } catch (e, stackTrace) {
    debugPrint(
      "ERROR OBTENIENDO PARADAS: $e",
    );

    debugPrint(
      stackTrace.toString(),
    );
  }
}



  // ============================================================
  // OBTENER RUTAS DE UNA PARADA
  // ============================================================

  Future<List<dynamic>> obtenerRutasDeParada(
    int idParada,
  ) async {
    try {
      final url = Uri.parse(
        '$baseUrl/obtener_ruta_por_parada.php'
        '?id_parada=$idParada',
      );

      final response =
          await http.get(url);

      if (response.statusCode == 200) {
        final data =
            jsonDecode(response.body);

        if (data['rutas'] is List) {
          return data['rutas'];
        }
      }
    } catch (e) {
      debugPrint(
        "Error obteniendo rutas de parada: $e",
      );
    }

    return [];
  }

  // ============================================================
  // OBTENER UNA RUTA POR ID
  //
  // IMPORTANTE:
  // Ya NO depende de listado_rutas.php.
  //
  // Utilizamos directamente:
  //
  // obtener_ruta.php?id_ruta=X
  //
  // Esto permite que las rutas provenientes de la IA
  // puedan dibujarse aunque listado_rutas.php falle.
  // ============================================================

  Future<void> obtenerRutaPorId(
    int idRuta,
    String nombre,
  ) async {
    _setLoading(true);

    // Limpiar ruta anterior
    _puntosRuta = [];

    // Limpiar horarios anteriores
    _horarios = [];

    // Generar color para la nueva ruta
    _colorRuta = Color.fromARGB(
      255,
      Random().nextInt(256),
      Random().nextInt(256),
      Random().nextInt(256),
    );

    notifyListeners();

    try {
      // ==========================================================
      // OBTENER INFORMACIÓN DIRECTAMENTE DESDE obtener_ruta.php
      // ==========================================================

      final url = Uri.parse(
        '$baseUrl/obtener_ruta.php'
        '?id_ruta=$idRuta',
      );

      final response =
          await http.get(url).timeout(
                const Duration(seconds: 10),
              );

      if (response.statusCode != 200) {
        debugPrint(
          "Error obtener_ruta.php: "
          "${response.statusCode}",
        );

        _puntosRuta = [];

        return;
      }

      // ==========================================================
      // DECODIFICAR JSON
      // ==========================================================

      dynamic data;

      try {
        data = jsonDecode(
          response.body,
        );
      } catch (e) {
        debugPrint(
          "JSON inválido en obtener_ruta.php: $e",
        );

        _puntosRuta = [];

        return;
      }

      if (data is! Map) {
        debugPrint(
          "Respuesta inválida de obtener_ruta.php.",
        );

        _puntosRuta = [];

        return;
      }

      // ==========================================================
      // VERIFICAR ERROR PHP
      // ==========================================================

      if (data["error"] != null) {
        debugPrint(
          "Error de ruta: ${data["error"]}",
        );

        _puntosRuta = [];

        return;
      }

      // ==========================================================
      // OBTENER OBJETO RUTA
      // ==========================================================

      final ruta = data["ruta"];

      if (ruta is! Map) {
        debugPrint(
          "No se encontró información de la ruta $idRuta.",
        );

        _puntosRuta = [];

        return;
      }

      // ==========================================================
      // OBTENER PUNTO DE INICIO
      // ==========================================================

      final latInicio =
          double.tryParse(
        ruta["punto_inicio_lat"]?.toString() ?? "",
      );

      final lngInicio =
          double.tryParse(
        ruta["punto_inicio_lng"]?.toString() ?? "",
      );

      // ==========================================================
      // OBTENER PUNTO FINAL
      // ==========================================================

      final latFin =
          double.tryParse(
        ruta["punto_fin_lat"]?.toString() ?? "",
      );

      final lngFin =
          double.tryParse(
        ruta["punto_fin_lng"]?.toString() ?? "",
      );

      // ==========================================================
      // VALIDAR COORDENADAS
      // ==========================================================

      if (latInicio == null ||
          lngInicio == null ||
          latFin == null ||
          lngFin == null) {
        debugPrint(
          "La ruta $idRuta no tiene coordenadas "
          "de inicio/final válidas.",
        );

        _puntosRuta = [];

        return;
      }

      final LatLng inicio = LatLng(
        latInicio,
        lngInicio,
      );

      final LatLng fin = LatLng(
        latFin,
        lngFin,
      );

      // ==========================================================
      // OBTENER PARADAS
      // ==========================================================

      final List<LatLng> paradas = [];

      final paradasJson = data["paradas"];

      if (paradasJson is List) {
        for (final p in paradasJson) {
          if (p is! Map) {
            continue;
          }

          final lat =
              double.tryParse(
            p["latitud"]?.toString() ?? "",
          );

          final lng =
              double.tryParse(
            p["longitud"]?.toString() ?? "",
          );

          if (lat != null &&
              lng != null) {
            paradas.add(
              LatLng(
                lat,
                lng,
              ),
            );
          }
        }
      }

      // ==========================================================
      // CONSTRUIR PUNTOS
      //
      // INICIO
      //   ↓
      // PARADAS
      //   ↓
      // FIN
      // ==========================================================

      final List<LatLng> puntos = [
        inicio,
        ...paradas,
        fin,
      ];

      // ==========================================================
      // GENERAR RUTA REAL CON OSRM
      // ==========================================================

      if (puntos.length >= 2) {
        await buscarRutaOSRM(
          puntos,
        );
      } else {
        _puntosRuta = puntos;
      }

      // ==========================================================
      // SI OSRM NO DEVOLVIÓ NADA
      // USAMOS LOS PUNTOS DIRECTOS
      // ==========================================================

      if (_puntosRuta.isEmpty) {
        _puntosRuta = puntos;
      }
    } catch (e) {
      debugPrint(
        "ERROR obtenerRutaPorId: $e",
      );

      _puntosRuta = [];
    } finally {
      _setLoading(false);
    }

    notifyListeners();
  }

  // ============================================================
  // GENERAR RUTA CON OSRM
  // ============================================================

  Future<void> buscarRutaOSRM(
    List<LatLng> puntos,
  ) async {
    if (puntos.length < 2) {
      _puntosRuta = puntos;
      notifyListeners();
      return;
    }

    try {
      final coords = puntos
          .map(
            (p) =>
                "${p.longitude},${p.latitude}",
          )
          .join(";");

      final url = Uri.parse(
        "https://router.project-osrm.org/"
        "route/v1/driving/"
        "$coords"
        "?overview=full&geometries=geojson",
      );

      final response =
          await http.get(url).timeout(
                const Duration(seconds: 15),
              );

      if (response.statusCode == 200) {
        final data =
            jsonDecode(response.body);

        if (data["routes"] is List &&
            data["routes"].isNotEmpty) {
          final geometry =
              data["routes"][0]["geometry"];

          if (geometry != null &&
              geometry["coordinates"] is List) {
            final coordinates =
                geometry["coordinates"] as List;

            final List<LatLng> rutaOSRM = [];

            for (final c in coordinates) {
              if (c is List &&
                  c.length >= 2) {
                final lng =
                    double.tryParse(
                  c[0].toString(),
                );

                final lat =
                    double.tryParse(
                  c[1].toString(),
                );

                if (lat != null &&
                    lng != null) {
                  rutaOSRM.add(
                    LatLng(
                      lat,
                      lng,
                    ),
                  );
                }
              }
            }

            if (rutaOSRM.isNotEmpty) {
              _puntosRuta = rutaOSRM;
              notifyListeners();
              return;
            }
          }
        }
      }

      // Si OSRM falla, utilizamos los puntos de la ruta
      _puntosRuta = puntos;
    } catch (e) {
      debugPrint(
        "ERROR OSRM: $e",
      );

      // Fallback
      _puntosRuta = puntos;
    }

    notifyListeners();
  }

  // ============================================================
  // OBTENER HORARIOS DE UNA RUTA
  // ============================================================

  Future<void> obtenerHorariosRuta(
    int idRuta,
  ) async {
    _setLoading(true);

    try {
      final url = Uri.parse(
        '$baseUrl/obtener_horario.php'
        '?id_ruta=$idRuta',
      );

      final response =
          await http.get(url);

      if (response.statusCode == 200) {
        final data =
            jsonDecode(response.body);

        if (data is Map &&
            data["horarios"] is List) {
          _horarios =
              List<Map<String, dynamic>>.from(
            data["horarios"],
          );
        } else {
          _horarios = [];
        }
      } else {
        _horarios = [];
      }
    } catch (e) {
      debugPrint(
        "Error horarios: $e",
      );

      _horarios = [];
    } finally {
      _setLoading(false);
    }

    notifyListeners();
  }

  // ============================================================
  // RUTA DESDE USUARIO HASTA UNA PARADA
  // ============================================================

  Future<void> obtenerRutaHastaParada(
    LatLng destino,
  ) async {
    if (_userLocation == null) {
      debugPrint(
        "No existe ubicación del usuario.",
      );
      return;
    }

    _setLoading(true);

    _horarios = [];

    try {
      final coords =
          "${_userLocation!.longitude},"
          "${_userLocation!.latitude};"
          "${destino.longitude},"
          "${destino.latitude}";

      final url = Uri.parse(
        "https://router.project-osrm.org/"
        "route/v1/driving/"
        "$coords"
        "?overview=full&geometries=geojson",
      );

      final response =
          await http.get(url).timeout(
                const Duration(seconds: 15),
              );

      if (response.statusCode == 200) {
        final data =
            jsonDecode(response.body);

        if (data["routes"] is List &&
            data["routes"].isNotEmpty) {
          final coordinates =
              data["routes"][0]
                  ["geometry"]
                  ["coordinates"];

          final List<LatLng> ruta = [];

          for (final c in coordinates) {
            if (c is List &&
                c.length >= 2) {
              final lng =
                  double.tryParse(
                c[0].toString(),
              );

              final lat =
                  double.tryParse(
                c[1].toString(),
              );

              if (lat != null &&
                  lng != null) {
                ruta.add(
                  LatLng(
                    lat,
                    lng,
                  ),
                );
              }
            }
          }

          if (ruta.isNotEmpty) {
            _puntosRuta = ruta;
            _colorRuta = Colors.red;
          } else {
            _puntosRuta = [
              _userLocation!,
              destino,
            ];
          }
        } else {
          _puntosRuta = [
            _userLocation!,
            destino,
          ];
        }
      } else {
        _puntosRuta = [
          _userLocation!,
          destino,
        ];
      }
    } catch (e) {
      debugPrint(
        "Error ruta usuario -> parada: $e",
      );

      _puntosRuta = [
        _userLocation!,
        destino,
      ];
    } finally {
      _setLoading(false);
    }

    notifyListeners();
  }

  // ============================================================
  // ACTUALIZAR PLAN
  // ============================================================

  Future<bool> actualizarPlan(
    int idUsuario,
    String nuevoPlan,
  ) async {
    try {
      final response =
          await http.post(
        Uri.parse(
          "$baseUrl/actualizar_plan.php",
        ),
        headers: {
          "Content-Type":
              "application/json",
        },
        body: jsonEncode({
          "id": idUsuario,
          "plan": nuevoPlan,
        }),
      );

      final data =
          jsonDecode(response.body);

      return data["success"] == true;
    } catch (e) {
      debugPrint(
        "Error actualizando plan: $e",
      );

      return false;
    }
  }

  // ============================================================
  // ELIMINAR CUENTA
  // ============================================================

  Future<bool> eliminarCuenta(
    int idUsuario,
  ) async {
    try {
      final response =
          await http.post(
        Uri.parse(
          "$baseUrl/eliminar_pasajero.php",
        ),
        headers: {
          "Content-Type":
              "application/json",
        },
        body: jsonEncode({
          "id": idUsuario,
        }),
      );

      final data =
          jsonDecode(response.body);

      return data["success"] == true;
    } catch (e) {
      debugPrint(
        "Error eliminando cuenta: $e",
      );

      return false;
    }
  }
}