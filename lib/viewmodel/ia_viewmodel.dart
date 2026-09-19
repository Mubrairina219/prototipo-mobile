import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class IaViewModel extends ChangeNotifier {
  static const String baseUrl =
      "http://localhost/api_prototipo";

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

  int? _idRutaRecomendada;
  int? get idRutaRecomendada => _idRutaRecomendada;

  List<dynamic> _rutas = [];
  List<dynamic> get rutas => _rutas;

  String _error = "";
  String get error => _error;

  // ============================================================
  // CONVERSACIONES
  // ============================================================

  List<Map<String, dynamic>> _conversaciones = [];
  List<Map<String, dynamic>> get conversaciones => _conversaciones;

  int? _idConversacionActual;
  int? get idConversacionActual => _idConversacionActual;

  String _tituloConversacionActual = "Nueva conversación";
  String get tituloConversacionActual => _tituloConversacionActual;

  // ============================================================
  // CREAR NUEVA CONVERSACIÓN
  // ============================================================

  Future<int?> crearConversacion(
    int idUsuario,
    String titulo,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/historial_ia.php"),
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "accion": "crear",
          "id_usuario": idUsuario,
          "titulo": titulo,
        }),
      ).timeout(const Duration(seconds: 15));

      final texto = utf8.decode(response.bodyBytes);
      final data = jsonDecode(texto);

      if (response.statusCode != 200 || data["success"] != true) {
        _error = data["mensaje"]?.toString() ??
            "No se pudo crear la conversación.";
        notifyListeners();
        return null;
      }

      final id = int.tryParse(
        data["id_conversacion"].toString(),
      );

      if (id != null) {
        _idConversacionActual = id;
        _tituloConversacionActual =
            data["titulo"]?.toString() ?? titulo;
      }

      return id;
    } catch (e) {
      _error = "No se pudo crear la conversación.";
      notifyListeners();
      return null;
    }
  }

  // ============================================================
  // NUEVO CHAT
  // ============================================================

  void nuevoChat() {
    _idConversacionActual = null;
    _tituloConversacionActual = "Nueva conversación";
    limpiarRespuesta(notificar: false);
    notifyListeners();
  }

  // ============================================================
  // LISTAR CONVERSACIONES
  // ============================================================

  Future<void> cargarConversaciones(int idUsuario) async {
    _cargandoHistorial = true;
    _error = "";
    notifyListeners();

    try {
      final url = Uri.parse(
        "$baseUrl/historial_ia.php"
        "?accion=conversaciones"
        "&id_usuario=$idUsuario",
      );

      final response = await http.get(
        url,
        headers: {"Accept": "application/json"},
      ).timeout(const Duration(seconds: 15));

      final texto = utf8.decode(response.bodyBytes);
      final data = jsonDecode(texto);

      if (response.statusCode != 200 || data["success"] != true) {
        _error = data["mensaje"]?.toString() ??
            "No se pudieron cargar las conversaciones.";
        return;
      }

      final lista = data["conversaciones"];

      if (lista is List) {
        _conversaciones = lista
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        _conversaciones = [];
      }
    } catch (e) {
      _error = "No se pudieron cargar las conversaciones.";
    } finally {
      _cargandoHistorial = false;
      notifyListeners();
    }
  }

  // ============================================================
  // CARGAR UNA CONVERSACIÓN
  // ============================================================

  Future<List<Map<String, dynamic>>> cargarConversacion(
    int idUsuario,
    int idConversacion,
  ) async {
    try {
      final url = Uri.parse(
        "$baseUrl/historial_ia.php"
        "?accion=chat"
        "&id_usuario=$idUsuario"
        "&id_conversacion=$idConversacion",
      );

      final response = await http.get(
        url,
        headers: {"Accept": "application/json"},
      ).timeout(const Duration(seconds: 15));

      final texto = utf8.decode(response.bodyBytes);
      final data = jsonDecode(texto);

      if (response.statusCode != 200 || data["success"] != true) {
        _error = data["mensaje"]?.toString() ??
            "No se pudo cargar la conversación.";
        notifyListeners();
        return [];
      }

      _idConversacionActual = idConversacion;
      _tituloConversacionActual =
          data["conversacion"]?["titulo"]?.toString() ??
              "Conversación";

      final mensajes = data["mensajes"];

      if (mensajes is List) {
        return mensajes
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      return [];
    } catch (e) {
      _error = "No se pudo cargar la conversación.";
      notifyListeners();
      return [];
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
    int idConversacion,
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

    _idConversacionActual = idConversacion;

    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/consulta_ia.php"),
        headers: {
          "Content-Type": "application/json; charset=utf-8",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "id_usuario": idUsuario,
          "pregunta": pregunta,
          "latitud": latitud,
          "longitud": longitud,
          "id_conversacion": idConversacion,
        }),
      ).timeout(const Duration(seconds: 15));

      final texto = utf8.decode(response.bodyBytes);
      final data = jsonDecode(texto);

      if (response.statusCode != 200) {
        _error =
            "El servidor respondió con el código ${response.statusCode}.";
        _respuesta = _error;
        return;
      }

      if (data is! Map<String, dynamic>) {
        _error = "La respuesta del servidor no tiene un formato válido.";
        _respuesta = _error;
        return;
      }

      if (data["success"] == true) {
        _respuesta = _string(data["respuesta"]);
        if (_respuesta.trim().isEmpty) {
          _respuesta = "La consulta fue procesada correctamente.";
        }

        _tipo = _string(data["tipo"]);
        _destino = _string(data["destino"]);

        final rutaPHP = data["ruta_recomendada"];

        if (rutaPHP is Map) {
          _rutaRecomendada = _string(rutaPHP["nombre"]);

          final rawId = rutaPHP["id"] ??
              rutaPHP["id_ruta"] ??
              data["id_ruta_recomendada"];

          _idRutaRecomendada = rawId == null
              ? null
              : int.tryParse(rawId.toString());
        } else {
          _rutaRecomendada = _string(rutaPHP);
          _idRutaRecomendada = data["id_ruta_recomendada"] == null
              ? null
              : int.tryParse(
                  data["id_ruta_recomendada"].toString(),
                );
        }

        _horarioProximo = _string(data["horario_proximo"]);

        final ocupacionPHP = data["ocupacion"];
        if (ocupacionPHP is Map) {
          final nivel = _string(ocupacionPHP["nivel"]);
          final porcentaje = ocupacionPHP["porcentaje"];

          if (nivel.isNotEmpty) {
            _ocupacion = porcentaje == null
                ? nivel
                : "$nivel (${porcentaje}%)";
          }
        } else {
          _ocupacion = _string(ocupacionPHP);
        }

        if (data["id_consulta"] != null) {
          _idConsulta = int.tryParse(
            data["id_consulta"].toString(),
          );
        }

        if (data["id_conversacion"] != null) {
          _idConversacionActual = int.tryParse(
            data["id_conversacion"].toString(),
          );
        }

        if (data["rutas"] is List) {
          _rutas = List<dynamic>.from(data["rutas"]);
        }
      } else {
        _error = _string(data["mensaje"]);
        if (_error.isEmpty) {
          _error = _string(data["error"]);
        }
        if (_error.isEmpty) {
          _error = "No se pudo procesar la consulta.";
        }
        _respuesta = _error;
      }
    } on http.ClientException {
      _error = "No se pudo comunicar con el servidor.";
      _respuesta = _error;
    } on FormatException {
      _error = "El servidor devolvió una respuesta inválida.";
      _respuesta = _error;
    } catch (e) {
      _error = "No se pudo conectar con el servidor.";
      _respuesta = _error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  String _string(dynamic value) => value?.toString() ?? "";

  void limpiarRespuesta({bool notificar = true}) {
    _respuesta = "";
    _error = "";
    _tipo = "";
    _destino = "";
    _rutaRecomendada = "";
    _horarioProximo = "";
    _ocupacion = "";
    _idConsulta = null;
    _idRutaRecomendada = null;
    _rutas = [];

    if (notificar) {
      notifyListeners();
    }
  }
}
