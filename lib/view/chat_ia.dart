import 'package:flutter/material.dart';
import '../viewmodel/ia_viewmodel.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ChatIAScreen extends StatefulWidget {
  final int idUsuario;
  final double? latitud;
  final double? longitud;

  const ChatIAScreen({
    super.key,
    required this.idUsuario,
    this.latitud,
    this.longitud,
    
  });

  @override
  State<ChatIAScreen> createState() =>
      _ChatIAScreenState();
}

class _ChatIAScreenState
    extends State<ChatIAScreen> {

  final TextEditingController _controller =
      TextEditingController();
  
  final ScrollController _scrollController =
    ScrollController();

  final List<Map<String, String>> _mensajes =
      [];
    
  bool _cargandoHistorial = true;

  final List<Map<String, dynamic>> _historialConsultas = [];

  final IaViewModel _iaViewModel =
      IaViewModel();


  @override
  void initState() {
    super.initState();

    print("=================================");
    print("CHAT IA INICIADO");
    print("Usuario: ${widget.idUsuario}");
    print("Latitud: ${widget.latitud}");
    print("Longitud: ${widget.longitud}");
    print("=================================");

    _iaViewModel.addListener(
      _actualizarChat,
    );

    _cargarHistorial();
  }

  // ============================================================
  // CARGAR HISTORIAL
  // ============================================================

Future<void> _cargarHistorial() async {
  if (mounted) {
    setState(() {
      _cargandoHistorial = true;
    });
  }

  try {
    final url = Uri.parse(
      '${IaViewModel.baseUrl}/historial_ia.php?id_usuario=${widget.idUsuario}',
    );

    debugPrint(">>> Cargando historial: $url");

    final response = await http.get(
      url,
      headers: {
        'Accept': 'application/json',
      },
    );

    debugPrint(
      ">>> Historial HTTP: ${response.statusCode}",
    );

    if (response.statusCode != 200) {
      debugPrint(
        ">>> Error HTTP: ${response.body}",
      );

      if (mounted) {
        setState(() {
          _cargandoHistorial = false;
        });
      }

      return;
    }

    final texto = utf8.decode(
      response.bodyBytes,
    );

    final data = jsonDecode(texto);

    if (data['success'] != true) {
      debugPrint(
        ">>> Error PHP: ${data['mensaje']}",
      );

      if (mounted) {
        setState(() {
          _cargandoHistorial = false;
        });
      }

      return;
    }

    final historial = data['historial'];

    if (historial is! List) {
      debugPrint(
        ">>> El historial no es una lista",
      );

      if (mounted) {
        setState(() {
          _cargandoHistorial = false;
        });
      }

      return;
    }

    final nuevosMensajes =
        <Map<String, String>>[];

    final nuevasConsultas =
        <Map<String, dynamic>>[];

    for (final item in historial) {
      if (item is! Map) {
        continue;
      }

      final pregunta =
          item['pregunta']
                  ?.toString()
                  .trim() ??
              '';

      final respuesta =
          item['respuesta']
                  ?.toString()
                  .trim() ??
              '';

      final idRuta =
          item['id_ruta_recomendada']
              ?.toString() ??
          '';

      final nombreRuta =
          item['ruta_recomendada']
                  ?.toString()
                  .trim() ??
              '';

      final tipo =
          item['tipo_consulta']
                  ?.toString()
                  .trim() ??
              '';

      final fecha =
          item['fecha_hora']
                  ?.toString()
                  .trim() ??
              '';

      final destino =
          item['destino']
                  ?.toString()
                  .trim() ??
              '';

      // Guardar consulta completa
      nuevasConsultas.add({
        'id': item['id'],
        'pregunta': pregunta,
        'respuesta': respuesta,
        'fecha_hora': fecha,
        'destino': destino,
        'id_ruta_recomendada':
            item['id_ruta_recomendada'],
        'ruta_recomendada': nombreRuta,
        'tipo_consulta': tipo,
      });

      // Pregunta
      if (pregunta.isNotEmpty) {
        nuevosMensajes.add({
          'tipo': 'usuario',
          'mensaje': pregunta,
          'idRuta': '',
          'ruta': '',
        });
      }

      // Respuesta
      if (respuesta.isNotEmpty) {
        nuevosMensajes.add({
          'tipo': 'ia',
          'mensaje': respuesta,
          'idRuta': idRuta,
          'ruta': nombreRuta,
        });
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _historialConsultas.clear();
      _historialConsultas.addAll(
        nuevasConsultas,
      );

      _mensajes.clear();
      _mensajes.addAll(
        nuevosMensajes,
      );

      _cargandoHistorial = false;
      _irAlFinal();
    });

    debugPrint(
      ">>> Consultas encontradas: "
      "${_historialConsultas.length}",
    );

    debugPrint(
      ">>> Mensajes cargados: "
      "${_mensajes.length}",
    );

  } catch (e, stackTrace) {
    debugPrint(
      ">>> ERROR CARGANDO HISTORIAL: $e",
    );

    debugPrint(
      "$stackTrace",
    );

    if (mounted) {
      setState(() {
        _cargandoHistorial = false;
      });
    }
  }
}

  // ============================================================
  // ACTUALIZAR UI
  // ============================================================

  void _actualizarChat() {
    if (!mounted) {
      return;
    }

    setState(() {});

    print(">>> ViewModel notificó un cambio");
    print(
      ">>> Loading: "
      "${_iaViewModel.loading}",
    );
    print(
      ">>> Historial: "
      "${_iaViewModel.historial.length}",
    );
    print(
      ">>> Respuesta: "
      "${_iaViewModel.respuesta}",
    );
    print(
      ">>> Tipo: "
      "${_iaViewModel.tipo}",
    );
    print(
      ">>> Destino: "
      "${_iaViewModel.destino}",
    );
    print(
      ">>> Ruta recomendada: "
      "${_iaViewModel.rutaRecomendada}",
    );
    print(
      ">>> Horario próximo: "
      "${_iaViewModel.horarioProximo}",
    );
    print(
      ">>> Ocupación: "
      "${_iaViewModel.ocupacion}",
    );
    print(
      ">>> Rutas: "
      "${_iaViewModel.rutas.length}",
    );
  }

  @override
  void dispose() {
    _iaViewModel.removeListener(
      _actualizarChat,
    );

    _iaViewModel.dispose();

    _controller.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  void _irAlFinal() {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scrollController.hasClients) {
      return;
    }

    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(
        milliseconds: 300,
      ),
      curve: Curves.easeOut,
    );
  });
}

  // ============================================================
  // ENVIAR MENSAJE
  // ============================================================

  Future<void> _enviarMensaje() async {
    final texto =
        _controller.text.trim();

    if (texto.isEmpty) {
      return;
    }

    if (_iaViewModel.loading) {
      return;
    }

    print("");
    print("=================================");
    print(">>> BOTÓN ENVIAR PRESIONADO");
    print(">>> Pregunta: $texto");
    print(
      ">>> Usuario: "
      "${widget.idUsuario}",
    );
    print(
      ">>> Latitud: "
      "${widget.latitud}",
    );
    print(
      ">>> Longitud: "
      "${widget.longitud}",
    );
    print("=================================");

    // ==========================================================
    // PREGUNTA DEL USUARIO
    // ==========================================================

    setState(() {
      _mensajes.add({
        "tipo": "usuario",
        "mensaje": texto,
      });
    });

    _controller.clear();
    _irAlFinal();

    // ==========================================================
    // MENSAJE TEMPORAL
    // ==========================================================

    setState(() {
      _mensajes.add({
        "tipo": "ia",
        "mensaje":
            "Estoy procesando tu consulta...",
      });
    });

    try {
      await _iaViewModel.enviarPregunta(
        widget.idUsuario,
        texto,
        widget.latitud,
        widget.longitud,
      );

      if (!mounted) {
        return;
      }

      // ========================================================
      // ELIMINAR MENSAJE TEMPORAL
      // ========================================================

      setState(() {
        _mensajes.removeWhere(
          (mensaje) =>
              mensaje["tipo"] == "ia" &&
              mensaje["mensaje"] ==
                  "Estoy procesando tu consulta...",
        );
      });

      // ========================================================
      // AGREGAR RESPUESTA
      // ========================================================

      final respuesta =
          _iaViewModel.respuesta.trim();

      final idRuta =
    _iaViewModel.idRutaRecomendada;

final nombreRuta =
    _iaViewModel.rutaRecomendada.trim();

setState(() {
  _mensajes.add({
    "tipo": "ia",
    "mensaje":
        respuesta.isEmpty
            ? "No se obtuvo una respuesta."
            : respuesta,
    "idRuta":
        idRuta?.toString() ?? "",
    "ruta":
        nombreRuta,
  });

  _irAlFinal();
});

      print(
        ">>> Respuesta agregada al chat",
      );
    } catch (e) {
      print("=================================");
      print(">>> ERROR EN CHAT IA");
      print(">>> $e");
      print("=================================");

      if (!mounted) {
        return;
      }

      setState(() {
        _mensajes.removeWhere(
          (mensaje) =>
              mensaje["tipo"] == "ia" &&
              mensaje["mensaje"] ==
                  "Estoy procesando tu consulta...",
        );

        _mensajes.add({
          "tipo": "ia",
          "mensaje":
              "Ocurrió un error al procesar tu consulta.",
        });
      });
    }
  }

  // ============================================================
  // INFORMACIÓN ESTRUCTURADA
  // ============================================================

  Widget _construirInformacionConsulta() {
    final bool tieneRuta =
        _iaViewModel.rutaRecomendada
            .trim()
            .isNotEmpty;

    final bool tieneHorario =
        _iaViewModel.horarioProximo
            .trim()
            .isNotEmpty;

    final bool tieneOcupacion =
        _iaViewModel.ocupacion
            .trim()
            .isNotEmpty;

    final bool tieneDestino =
        _iaViewModel.destino
            .trim()
            .isNotEmpty;

    final bool tieneRutas =
        _iaViewModel.rutas.isNotEmpty;

    if (
      !tieneRuta &&
      !tieneHorario &&
      !tieneOcupacion &&
      !tieneDestino &&
      !tieneRutas
    ) {
      return const SizedBox.shrink();
    }

    return Container(
      margin:
          const EdgeInsets.fromLTRB(
        12,
        4,
        12,
        8,
      ),
      padding:
          const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: Colors.blue.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color:
                    Colors.blue.shade700,
              ),
              const SizedBox(width: 8),
              Text(
                "Información del transporte",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Colors.blue.shade800,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (tieneDestino)
            _datoConsulta(
              Icons.location_on,
              "Destino",
              _iaViewModel.destino,
            ),

          if (tieneRuta)
            _datoConsulta(
              Icons.directions_bus,
              "Ruta recomendada",
              _iaViewModel.rutaRecomendada,
            ),

          if (tieneHorario)
            _datoConsulta(
              Icons.access_time,
              "Próximo horario",
              _iaViewModel.horarioProximo,
            ),

          if (tieneOcupacion)
            _datoConsulta(
              Icons.people,
              "Ocupación",
              _iaViewModel.ocupacion,
            ),

          if (tieneRutas) ...[
            const SizedBox(height: 8),

            Text(
              "Rutas encontradas",
              style: TextStyle(
                fontWeight:
                    FontWeight.bold,
                color:
                    Colors.blue.shade800,
              ),
            ),

            const SizedBox(height: 6),

            ..._iaViewModel.rutas.map(
              (ruta) =>
                  _construirRuta(ruta),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // DATO
  // ============================================================

  Widget _datoConsulta(
    IconData icono,
    String titulo,
    String valor,
  ) {
    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 9,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            icono,
            size: 20,
            color:
                Colors.blue.shade700,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: RichText(
              text: TextSpan(
                style:
                    const TextStyle(
                  color:
                      Colors.black87,
                  fontSize: 14,
                ),
                children: [
                  TextSpan(
                    text:
                        "$titulo: ",
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: valor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RUTA
  // ============================================================

  Widget _construirRuta(
    dynamic ruta,
  ) {
    if (ruta is Map) {
      final nombre =
          ruta["nombre"]
                  ?.toString() ??
              ruta["nombre_ruta"]
                  ?.toString() ??
              ruta["ruta"]
                  ?.toString() ??
              "Ruta";

      final id =
          ruta["id"]
                  ?.toString() ??
              ruta["id_ruta"]
                  ?.toString() ??
              "";

      final descripcion =
          ruta["descripcion"]
                  ?.toString() ??
              "";

      return Container(
        margin:
            const EdgeInsets.only(
          top: 6,
        ),
        padding:
            const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.directions_bus,
              size: 20,
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    nombre,
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  if (id.isNotEmpty)
                    Text(
                      "ID: $id",
                      style:
                          TextStyle(
                        fontSize: 12,
                        color: Colors
                            .grey
                            .shade600,
                      ),
                    ),

                  if (
                    descripcion
                        .isNotEmpty
                  )
                    Padding(
                      padding:
                          const EdgeInsets
                              .only(
                        top: 3,
                      ),
                      child: Text(
                        descripcion,
                        style:
                            const TextStyle(
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin:
          const EdgeInsets.only(
        top: 6,
      ),
      padding:
          const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(10),
      ),
      child: Text(
        ruta.toString(),
      ),
    );
  }

  // ============================================================
  // LIMPIAR CHAT VISUAL
  // ============================================================

  void _limpiarChat() {
    setState(() {
      _mensajes.clear();
    });

    _iaViewModel
        .limpiarRespuesta();
  }

  // ============================================================
// MOSTRAR HISTORIAL
// ============================================================

void _mostrarHistorial() {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.40,
        maxChildSize: 0.95,
        expand: false,
        builder: (
          context,
          scrollController,
        ) {
          final historial =
              _historialConsultas;

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(25),
              ),
            ),
            child: Column(
              children: [
                // ==================================================
                // ENCABEZADO
                // ==================================================

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    15,
                    10,
                    10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.history,
                        color: Colors.blueAccent,
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Text(
                          "Historial de consultas "
                          "(${historial.length})",
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      IconButton(
                        icon: const Icon(
                          Icons.close,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // ==================================================
                // HISTORIAL
                // ==================================================

                Expanded(
                  child: historial.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(30),
                            child: Column(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.history,
                                  size: 55,
                                  color: Colors.grey,
                                ),

                                SizedBox(height: 15),

                                Text(
                                  "No tienes consultas anteriores.",
                                  textAlign:
                                      TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller:
                              scrollController,
                          padding:
                              const EdgeInsets.all(12),
                          itemCount:
                              historial.length,
                          itemBuilder:
                              (context, index) {
                            final consulta =
                                historial[index];

                            final pregunta =
                                consulta['pregunta']
                                        ?.toString()
                                        .trim() ??
                                    '';

                            final respuesta =
                                consulta['respuesta']
                                        ?.toString()
                                        .trim() ??
                                    '';

                            final tipo =
                                consulta['tipo_consulta']
                                        ?.toString()
                                        .trim() ??
                                    '';

                            final fecha =
                                consulta['fecha_hora']
                                        ?.toString()
                                        .trim() ??
                                    '';

                            final destino =
                                consulta['destino']
                                        ?.toString()
                                        .trim() ??
                                    '';

                            final idRuta =
                                int.tryParse(
                              consulta[
                                      'id_ruta_recomendada']
                                  ?.toString() ??
                                  '',
                            );

                            final nombreRuta =
                                consulta[
                                        'ruta_recomendada']
                                    ?.toString()
                                    .trim() ??
                                '';

                            return Card(
                              margin:
                                  const EdgeInsets.only(
                                bottom: 12,
                              ),
                              elevation: 2,
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(
                                  15,
                                ),
                              ),
                              child: Padding(
                                padding:
                                    const EdgeInsets.all(
                                  14,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    // ==================================
                                    // PREGUNTA
                                    // ==================================

                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding:
                                              const EdgeInsets.all(
                                            7,
                                          ),
                                          decoration:
                                              BoxDecoration(
                                            color: Colors
                                                .blueAccent
                                                .withOpacity(
                                              0.10,
                                            ),
                                            shape:
                                                BoxShape.circle,
                                          ),
                                          child:
                                              const Icon(
                                            Icons.person,
                                            size: 18,
                                            color:
                                                Colors.blueAccent,
                                          ),
                                        ),

                                        const SizedBox(
                                          width: 10,
                                        ),

                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment
                                                    .start,
                                            children: [
                                              const Text(
                                                "Tu pregunta",
                                                style:
                                                    TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      Colors.grey,
                                                  fontWeight:
                                                      FontWeight.bold,
                                                ),
                                              ),

                                              const SizedBox(
                                                height: 3,
                                              ),

                                              Text(
                                                pregunta.isEmpty
                                                    ? "Sin pregunta"
                                                    : pregunta,
                                                style:
                                                    const TextStyle(
                                                  fontWeight:
                                                      FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height: 12,
                                    ),

                                    // ==================================
                                    // RESPUESTA IA
                                    // ==================================

                                    Container(
                                      padding:
                                          const EdgeInsets.all(
                                        11,
                                      ),
                                      decoration:
                                          BoxDecoration(
                                        color: Colors
                                            .blue
                                            .shade50,
                                        borderRadius:
                                            BorderRadius.circular(
                                          12,
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.auto_awesome,
                                            size: 19,
                                            color:
                                                Colors.blueAccent,
                                          ),

                                          const SizedBox(
                                            width: 8,
                                          ),

                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment
                                                      .start,
                                              children: [
                                                const Text(
                                                  "Asistente IA",
                                                  style:
                                                      TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        Colors.blueAccent,
                                                    fontWeight:
                                                        FontWeight.bold,
                                                  ),
                                                ),

                                                const SizedBox(
                                                  height: 4,
                                                ),

                                                Text(
                                                  respuesta.isEmpty
                                                      ? "Sin respuesta"
                                                      : respuesta,
                                                  style:
                                                      const TextStyle(
                                                    fontSize: 14,
                                                    color:
                                                        Colors.black87,
                                                    height: 1.4,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // ==================================
                                    // DESTINO
                                    // ==================================

                                    if (destino.isNotEmpty)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(
                                          top: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons
                                                  .location_on_outlined,
                                              size: 17,
                                              color: Colors
                                                  .grey
                                                  .shade700,
                                            ),

                                            const SizedBox(
                                              width: 6,
                                            ),

                                            Expanded(
                                              child: Text(
                                                "Destino: $destino",
                                                style:
                                                    const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                    // ==================================
                                    // RUTA
                                    // ==================================

                                    if (idRuta != null)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(
                                          top: 10,
                                        ),
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            Navigator.pop(
                                              context,
                                            );

                                            _mostrarRutaEnMapa(
                                              idRuta,
                                              nombreRuta.isEmpty
                                                  ? "Ruta"
                                                  : nombreRuta,
                                            );
                                          },
                                          icon:
                                              const Icon(
                                            Icons
                                                .map_outlined,
                                            size: 18,
                                          ),
                                          label:
                                              Text(
                                            nombreRuta.isEmpty
                                                ? "Mostrar ruta"
                                                : "Mostrar $nombreRuta",
                                          ),
                                          style:
                                              OutlinedButton.styleFrom(
                                            foregroundColor:
                                                Colors.blueAccent,
                                            side:
                                                const BorderSide(
                                              color:
                                                  Colors.blueAccent,
                                            ),
                                            shape:
                                                RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                10,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),

                                    // ==================================
                                    // INFORMACIÓN
                                    // ==================================

                                    if (tipo.isNotEmpty ||
                                        fecha.isNotEmpty)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(
                                          top: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            if (tipo.isNotEmpty)
                                              Container(
                                                padding:
                                                    const EdgeInsets
                                                        .symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration:
                                                    BoxDecoration(
                                                  color: Colors
                                                      .blue
                                                      .shade50,
                                                  borderRadius:
                                                      BorderRadius
                                                          .circular(
                                                    8,
                                                  ),
                                                ),
                                                child:
                                                    Text(
                                                  tipo,
                                                  style:
                                                      TextStyle(
                                                    fontSize: 11,
                                                    color: Colors
                                                        .blue
                                                        .shade700,
                                                  ),
                                                ),
                                              ),

                                            const Spacer(),

                                            if (fecha.isNotEmpty)
                                              Text(
                                                fecha,
                                                style:
                                                    TextStyle(
                                                  fontSize: 11,
                                                  color: Colors
                                                      .grey
                                                      .shade600,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

void _mostrarRutaEnMapa(
  int idRuta,
  String nombreRuta,
) {
  Navigator.pop(
    context,
    {
      "mostrarRuta": true,
      "idRuta": idRuta,
      "nombreRuta": nombreRuta,
    },
  );
}

  // ============================================================
  // BUILD
  // ============================================================

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Row(
        children: [
          Icon(Icons.auto_awesome),
          SizedBox(width: 8),
          Text("Asistente IA"),
        ],
      ),
      backgroundColor: Colors.blueAccent,
      foregroundColor: Colors.white,
      actions: [
        if (_mensajes.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: "Limpiar conversación",
            onPressed: _limpiarChat,
          ),
          IconButton(
  icon: const Icon(Icons.history),
  tooltip: "Ver historial",
  onPressed: () async {
    await _cargarHistorial();

    if (!mounted) {
      return;
    }

    _mostrarHistorial();
  },
),
      ],
    ),

    body: SafeArea(
      child: Column(
        children: [
          // ======================================================
          // ÁREA DESPLAZABLE
          // ======================================================

          Expanded(
            child: _cargandoHistorial
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _mensajes.isEmpty
                    ? const Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(25),
                          child: Text(
                            "Hola 👋\n\n"
                            "Soy tu asistente de transporte.\n\n"
                            "Puedes preguntarme cosas como:\n\n"
                            "• ¿Qué bus me lleva al centro?\n"
                            "• ¿Cuál es la parada más cercana?\n"
                            "• ¿A qué hora pasa el próximo bus?\n"
                            "• ¿Hay una ruta alternativa?\n"
                            "• ¿Qué línea pasa por el hospital?",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                            ),
                          ),
                        ),
                      )
                    : ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(12),
                        children: [
                          // ==================================================
                          // MENSAJES
                          // ==================================================

                          ..._mensajes.asMap().entries.map(
  (entry) {
    final int index = entry.key;
    final mensaje = entry.value;

    final bool esUsuario =
        mensaje["tipo"] == "usuario";

    final int? idRutaMensaje =
        int.tryParse(
      mensaje["idRuta"] ?? "",
    );

    final String nombreRuta =
        mensaje["ruta"]?.trim() ?? "";

    final bool tieneRuta =
        !esUsuario &&
        idRutaMensaje != null;

    return Align(
      alignment: esUsuario
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(
          bottom: 10,
        ),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.of(context)
                      .size
                      .width *
                  0.80,
        ),
        decoration: BoxDecoration(
          color: esUsuario
              ? Colors.blueAccent
              : Colors.white,
          borderRadius:
              BorderRadius.only(
            topLeft:
                const Radius.circular(18),
            topRight:
                const Radius.circular(18),
            bottomLeft:
                Radius.circular(
              esUsuario ? 18 : 4,
            ),
            bottomRight:
                Radius.circular(
              esUsuario ? 4 : 18,
            ),
          ),
          border: !esUsuario
              ? Border.all(
                  color:
                      Colors.blue.shade100,
                )
              : null,
          boxShadow: !esUsuario
              ? [
                  BoxShadow(
                    color: Colors.black
                        .withOpacity(0.05),
                    blurRadius: 6,
                    offset:
                        const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            // ==================================================
            // MENSAJE
            // ==================================================

            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                if (!esUsuario) ...[
                  Container(
                    padding:
                        const EdgeInsets.all(5),
                    decoration:
                        BoxDecoration(
                      color: Colors.blueAccent
                          .withOpacity(0.12),
                      shape:
                          BoxShape.circle,
                    ),
                    child:
                        const Icon(
                      Icons.auto_awesome,
                      size: 17,
                      color:
                          Colors.blueAccent,
                    ),
                  ),

                  const SizedBox(
                    width: 8,
                  ),
                ],

                Expanded(
                  child: Text(
                    mensaje["mensaje"] ??
                        "",
                    style: TextStyle(
                      color: esUsuario
                          ? Colors.white
                          : Colors.black87,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),

            // ==================================================
            // MOSTRAR RUTA
            // ==================================================

            if (tieneRuta)
              Padding(
                padding:
                    const EdgeInsets.only(
                  top: 12,
                ),
                child: SizedBox(
                  width:
                      double.infinity,
                  child:
                      OutlinedButton.icon(
                    onPressed: () {
                      _mostrarRutaEnMapa(
                        idRutaMensaje!,
                        nombreRuta.isEmpty
                            ? "Ruta"
                            : nombreRuta,
                      );
                    },
                    icon: const Icon(
                      Icons.map_outlined,
                      size: 19,
                    ),
                    label: const Text(
                      "Mostrar ruta",
                    ),
                    style:
                        OutlinedButton.styleFrom(
                      foregroundColor:
                          Colors.blueAccent,
                      side:
                          const BorderSide(
                        color:
                            Colors.blueAccent,
                      ),
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius
                                .circular(
                          12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  },
),

                          // ==================================================
                          // INFORMACIÓN ESTRUCTURADA
                          // ==================================================

                          if (!_iaViewModel.loading &&
                              !_cargandoHistorial)
                            _construirInformacionConsulta(),

                          // ==================================================
                          // CARGANDO
                          // ==================================================

                          if (_iaViewModel.loading)
                            const Padding(
                              padding: EdgeInsets.only(
                                left: 5,
                                right: 5,
                                bottom: 10,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child:
                                        CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    "Procesando consulta...",
                                    style: TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
          ),

          // ======================================================
          // CAMPO DE TEXTO
          // ======================================================

          Container(
            padding: const EdgeInsets.fromLTRB(
              10,
              8,
              10,
              10,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled:
                        !_iaViewModel.loading &&
                        !_iaViewModel.cargandoHistorial,
                    textInputAction: TextInputAction.send,
                    minLines: 1,
                    maxLines: 4,

                    onSubmitted: (_) {
                      if (!_iaViewModel.loading &&
                          !_cargandoHistorial) {
                        _enviarMensaje();
                      }
                    },

                    decoration: InputDecoration(
                      hintText:
                          "Escribe tu pregunta...",

                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(25),
                      ),

                      enabledBorder:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(25),
                        borderSide: BorderSide(
                          color: Colors.grey.shade400,
                        ),
                      ),

                      focusedBorder:
                          OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(25),
                        borderSide:
                            const BorderSide(
                          color: Colors.blueAccent,
                          width: 2,
                        ),
                      ),

                      contentPadding:
                          const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                FloatingActionButton(
                  mini: true,
                  onPressed:
                      _iaViewModel.loading ||
                              _cargandoHistorial
                          ? null
                          : _enviarMensaje,

                  child: _iaViewModel.loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
}