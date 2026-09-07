import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class IaViewModel extends ChangeNotifier {
  static const String baseUrl =
      "http://localhost/api_prototipo";

  // ============================================================
  // ESTADO
  // ============================================================

  bool _loading = false;

  bool get loading => _loading;

  bool _cargandoHistorial = false;

  bool get cargandoHistorial => _cargandoHistorial;

  String _respuesta = "";

  String get respuesta => _respuesta;

  String _tipo = "";

  String get tipo => _tipo;

  String _destino = "";

  String get destino => _destino;

  String _rutaRecomendada = "";

  String get rutaRecomendada => _rutaRecomendada;

  String _horarioProximo = "";

  String get horarioProximo => _horarioProximo;

  String _ocupacion = "";

  String get ocupacion => _ocupacion;

  int? _idConsulta;

  int? get idConsulta => _idConsulta;

  List<dynamic> _rutas = [];

  List<dynamic> get rutas => _rutas;

  String _error = "";

  String get error => _error;

  int? _idRutaRecomendada;

  int? get idRutaRecomendada =>
    _idRutaRecomendada;

  // ============================================================
  // HISTORIAL
  // ============================================================

  List<Map<String, dynamic>> _historial = [];

  List<Map<String, dynamic>> get historial => _historial;

  // ============================================================
  // CARGAR HISTORIAL
  // ============================================================

  Future<void> cargarHistorial(int idUsuario) async {
    if (_cargandoHistorial) {
      return;
    }

    print("");
    print("========================================");
    print(">>> CARGANDO HISTORIAL IA");
    print(">>> Usuario: $idUsuario");
    print("========================================");

    _cargandoHistorial = true;
    _error = "";

    notifyListeners();

    try {
      final url = Uri.parse(
        "$baseUrl/consulta_ia.php"
        "?accion=historial"
        "&id_usuario=$idUsuario",
      );

      print(">>> URL HISTORIAL:");
      print(url);

      final response = await http.get(
        url,
        headers: {
          "Accept": "application/json",
        },
      ).timeout(
        const Duration(seconds: 15),
      );

      print(">>> STATUS HISTORIAL: ${response.statusCode}");

      final respuestaTexto =
          utf8.decode(response.bodyBytes);

      print(">>> RESPUESTA HISTORIAL:");
      print(respuestaTexto);

      if (response.statusCode != 200) {
        _error =
            "No se pudo cargar el historial.";
        return;
      }

      dynamic data;

      try {
        data = jsonDecode(respuestaTexto);
      } catch (e) {
        print(">>> ERROR JSON HISTORIAL:");
        print(e);

        _error =
            "El historial devolvió una respuesta inválida.";

        return;
      }

      if (data is! Map<String, dynamic>) {
        _error =
            "El formato del historial no es válido.";

        return;
      }

      if (data["success"] != true) {
        _error =
            data["mensaje"]?.toString() ??
                "No se pudo cargar el historial.";

        return;
      }

      final historialServidor =
          data["historial"];

      if (historialServidor is List) {
        _historial = historialServidor
            .map<Map<String, dynamic>>(
              (elemento) {
                if (elemento is Map) {
                  return Map<String, dynamic>.from(
                    elemento,
                  );
                }

                return <String, dynamic>{
                  "id": null,
                  "pregunta": "",
                  "respuesta": elemento.toString(),
                };
              },
            )
            .toList();
      } else {
        _historial = [];
      }

      print(
        ">>> CONSULTAS EN HISTORIAL: "
        "${_historial.length}",
      );

      print("========================================");
    } on http.ClientException catch (e) {
      print(">>> ERROR HTTP HISTORIAL:");
      print(e);

      _error =
          "No se pudo comunicar con el servidor.";
    } on FormatException catch (e) {
      print(">>> ERROR FORMATO HISTORIAL:");
      print(e);

      _error =
          "El servidor devolvió un historial inválido.";
    } catch (e) {
      print(">>> ERROR GENERAL HISTORIAL:");
      print(e);

      _error =
          "No se pudo cargar el historial.";
    } finally {
      _cargandoHistorial = false;

      notifyListeners();

      print(">>> FIN CARGAR HISTORIAL");
      print("========================================");
    }
  }

  // ============================================================
  // ENVIAR PREGUNTA
  // ============================================================

  Future<void> enviarPregunta(
  int idUsuario,
  String pregunta,
  double? latitud,
  double? longitud,
) async {
  _loading = true;
  _error = "";

  _respuesta = "Estoy procesando tu consulta...";

  _tipo = "";
  _destino = "";
  _rutaRecomendada = "";
  _horarioProximo = "";
  _ocupacion = "";
  _idConsulta = null;
  _idRutaRecomendada = null;
  _rutas = [];

  notifyListeners();

  try {
    final url = Uri.parse(
      "$baseUrl/consulta_ia.php",
    );

    final body = jsonEncode({
      "id_usuario": idUsuario,
      "pregunta": pregunta,
      "latitud": latitud,
      "longitud": longitud,
    });

    final response = await http
        .post(
          url,
          headers: {
            "Content-Type": "application/json; charset=utf-8",
            "Accept": "application/json",
          },
          body: utf8.encode(body),
        )
        .timeout(
          const Duration(seconds: 15),
        );

    final respuestaTexto =
        utf8.decode(response.bodyBytes);

    if (response.statusCode != 200) {
      _error =
          "El servidor respondió con el código "
          "${response.statusCode}.";

      _respuesta = _error;

      return;
    }

    dynamic data;

    try {
      data = jsonDecode(respuestaTexto);
    } catch (e) {
      _error =
          "El servidor devolvió una respuesta "
          "que no se pudo interpretar.";

      _respuesta = _error;

      return;
    }

    if (data is! Map<String, dynamic>) {
      _error =
          "La respuesta del servidor no tiene "
          "un formato válido.";

      _respuesta = _error;

      return;
    }

    if (data["success"] == true) {
      // ======================================================
      // RESPUESTA
      // ======================================================

      final respuestaServidor =
          data["respuesta"];

      if (respuestaServidor != null &&
          respuestaServidor
              .toString()
              .trim()
              .isNotEmpty) {
        _respuesta =
            respuestaServidor.toString();
      } else {
        _respuesta =
            "La consulta fue procesada correctamente.";
      }

      // ======================================================
      // DATOS ESTRUCTURADOS
      // ======================================================

      _tipo =
          _convertirString(data["tipo"]);

      _destino =
          _convertirString(data["destino"]);

      // ======================================================
      // RUTA RECOMENDADA
      // ======================================================

      final rutaPHP =
          data["ruta_recomendada"];

      if (rutaPHP is Map) {
        _rutaRecomendada =
            _convertirString(
          rutaPHP["nombre"],
        );

        // ID de la ruta recomendada
        final rawIdRuta =
            rutaPHP["id"] ??
            rutaPHP["id_ruta"] ??
            data["id_ruta_recomendada"];

        _idRutaRecomendada =
            rawIdRuta == null
                ? null
                : int.tryParse(
                    rawIdRuta.toString(),
                  );
      } else {
        _rutaRecomendada =
            _convertirString(rutaPHP);

        final rawIdRuta =
            data["id_ruta_recomendada"];

        _idRutaRecomendada =
            rawIdRuta == null
                ? null
                : int.tryParse(
                    rawIdRuta.toString(),
                  );
      }

      // ======================================================
      // HORARIO
      // ======================================================

      _horarioProximo =
          _convertirString(
        data["horario_proximo"],
      );

      // ======================================================
      // OCUPACIÓN
      // ======================================================

      final ocupacionPHP =
          data["ocupacion"];

      if (ocupacionPHP is Map) {
        final nivel =
            _convertirString(
          ocupacionPHP["nivel"],
        );

        final porcentaje =
            ocupacionPHP["porcentaje"];

        if (nivel.isNotEmpty) {
          if (porcentaje != null) {
            _ocupacion =
                "$nivel ($porcentaje%)";
          } else {
            _ocupacion = nivel;
          }
        }
      } else {
        _ocupacion =
            _convertirString(
          ocupacionPHP,
        );
      }

      // ======================================================
      // ID CONSULTA
      // ======================================================

      if (data["id_consulta"] != null) {
        _idConsulta =
            int.tryParse(
          data["id_consulta"].toString(),
        );
      }

      // ======================================================
      // RUTAS
      // ======================================================

      if (data["rutas"] is List) {
        _rutas =
            List<dynamic>.from(
          data["rutas"],
        );
      } else {
        _rutas = [];
      }
    } else {
      final mensaje =
          data["mensaje"];

      final errorServidor =
          data["error"];

      if (mensaje != null &&
          mensaje
              .toString()
              .trim()
              .isNotEmpty) {
        _error =
            mensaje.toString();
      } else if (errorServidor != null &&
          errorServidor
              .toString()
              .trim()
              .isNotEmpty) {
        _error =
            errorServidor.toString();
      } else {
        _error =
            "No se pudo procesar la consulta.";
      }

      _respuesta = _error;
    }
  } on http.ClientException catch (e) {
    _error =
        "No se pudo comunicar con el servidor.";

    _respuesta = _error;
  } on FormatException catch (e) {
    _error =
        "El servidor devolvió una respuesta inválida.";

    _respuesta = _error;
  } catch (e) {
    _error =
        "No se pudo conectar con el servidor.";

    _respuesta = _error;
  } finally {
    _loading = false;

    notifyListeners();
  }
}

  // ============================================================
  // CONVERTIR A STRING
  // ============================================================

  String _convertirString(dynamic valor) {
    if (valor == null) {
      return "";
    }

    return valor.toString();
  }

  // ============================================================
  // LIMPIAR RESPUESTA
  // ============================================================

  void limpiarRespuesta() {
    _respuesta = "";
    _error = "";

    _tipo = "";
    _destino = "";
    _rutaRecomendada = "";
    _horarioProximo = "";
    _ocupacion = "";

    _idConsulta = null;
    _rutas = [];

    notifyListeners();
  }

  // ============================================================
  // LIMPIAR HISTORIAL VISUAL
  // ============================================================

  void limpiarHistorialVisual() {
    _historial.clear();

    notifyListeners();
  }
}