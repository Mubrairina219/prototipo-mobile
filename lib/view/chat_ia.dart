import 'package:flutter/material.dart';
import '../viewmodel/ia_viewmodel.dart';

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
  State<ChatIAScreen> createState() => _ChatIAScreenState();
}

class _ChatIAScreenState extends State<ChatIAScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final IaViewModel _iaViewModel = IaViewModel();

  final List<Map<String, dynamic>> _mensajes = [];

  bool _cargandoConversacion = false;
  bool _mostrarPanelHistorial = false;

  @override
  void initState() {
    super.initState();
    _iaViewModel.addListener(_actualizarUI);

    // Cada vez que se entra al asistente comienza un chat nuevo.
    _iaViewModel.nuevoChat();
  }

  @override
  void dispose() {
    _iaViewModel.removeListener(_actualizarUI);
    _iaViewModel.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _actualizarUI() {
    if (mounted) setState(() {});
  }

  // ============================================================
  // NUEVO CHAT
  // ============================================================

  void _nuevoChat() {
    setState(() {
      _mensajes.clear();
      _cargandoConversacion = false;
    });

    _iaViewModel.nuevoChat();
    _controller.clear();

    if (_mostrarPanelHistorial) {
      Navigator.pop(context);
      _mostrarPanelHistorial = false;
    }
  }

  // ============================================================
  // ABRIR HISTORIAL
  // ============================================================

  Future<void> _abrirHistorial() async {
    await _iaViewModel.cargarConversaciones(widget.idUsuario);

    if (!mounted) return;

    setState(() {
      _mostrarPanelHistorial = true;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _construirHistorial(),
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _mostrarPanelHistorial = false;
        });
      }
    });
  }

  Widget _construirHistorial() {
    final conversaciones = _iaViewModel.conversaciones;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                child: Row(
                  children: [
                    Container(
                      width: 4,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.blueAccent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "Conversaciones",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _nuevoChat();
                    },
                    icon: const Icon(Icons.add),
                    label: const Text("Nuevo chat"),
                  ),
                ),
              ),

              const Divider(height: 1),

              Expanded(
                child: conversaciones.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(30),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 55,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 15),
                              Text(
                                "Todavía no tienes conversaciones guardadas.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        itemCount: conversaciones.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 3),
                        itemBuilder: (context, index) {
                          final conversacion = conversaciones[index];

                          final int? id = int.tryParse(
                            conversacion['id']?.toString() ?? '',
                          );

                          final titulo =
                              conversacion['titulo']?.toString().trim() ??
                                  'Conversación';

                          final fecha =
                              conversacion['fecha_ultima_consulta']
                                      ?.toString() ??
                                  '';

                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.chat_bubble_outline,
                                color: Colors.blue.shade700,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              titulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: fecha.isEmpty
                                ? null
                                : Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      fecha,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: Colors.grey,
                            ),
                            onTap: id == null
                                ? null
                                : () async {
                                    Navigator.pop(context);
                                    await _cargarConversacion(id);
                                  },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // CARGAR CONVERSACIÓN ANTERIOR
  // ============================================================

  Future<void> _cargarConversacion(int idConversacion) async {
    setState(() {
      _cargandoConversacion = true;
      _mensajes.clear();
    });

    final mensajes = await _iaViewModel.cargarConversacion(
      widget.idUsuario,
      idConversacion,
    );

    if (!mounted) return;

    final nuevos = <Map<String, dynamic>>[];

    for (final item in mensajes) {
      final pregunta = item['pregunta']?.toString().trim() ?? '';
      final respuesta = item['respuesta']?.toString().trim() ?? '';
      final idRuta = item['id_ruta_recomendada']?.toString() ?? '';
      final ruta = item['ruta_recomendada']?.toString().trim() ?? '';

      if (pregunta.isNotEmpty) {
        nuevos.add({
          'tipo': 'usuario',
          'mensaje': pregunta,
          'idRuta': '',
          'ruta': '',
        });
      }

      if (respuesta.isNotEmpty) {
        nuevos.add({
          'tipo': 'ia',
          'mensaje': respuesta,
          'idRuta': idRuta,
          'ruta': ruta,
        });
      }
    }

    setState(() {
      _mensajes
        ..clear()
        ..addAll(nuevos);
      _cargandoConversacion = false;
    });

    _irAlFinal();
  }

  // ============================================================
  // ENVIAR
  // ============================================================

  Future<void> _enviarMensaje() async {
    final texto = _controller.text.trim();

    if (texto.isEmpty || _iaViewModel.loading || _cargandoConversacion) {
      return;
    }

    // Si es un chat nuevo, crear la conversación usando la primera pregunta.
    if (_iaViewModel.idConversacionActual == null) {
      final id = await _iaViewModel.crearConversacion(
        widget.idUsuario,
        texto,
      );

      if (!mounted) return;

      if (id == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("No se pudo iniciar la conversación."),
          ),
        );
        return;
      }
    }

    final idConversacion = _iaViewModel.idConversacionActual;

    if (idConversacion == null) return;

    setState(() {
      _mensajes.add({
        'tipo': 'usuario',
        'mensaje': texto,
        'idRuta': '',
        'ruta': '',
      });
    });

    _controller.clear();
    _irAlFinal();

    await _iaViewModel.enviarPregunta(
      widget.idUsuario,
      texto,
      widget.latitud,
      widget.longitud,
      idConversacion,
    );

    if (!mounted) return;

    setState(() {
      _mensajes.add({
        'tipo': 'ia',
        'mensaje': _iaViewModel.respuesta.trim().isEmpty
            ? 'No se obtuvo una respuesta.'
            : _iaViewModel.respuesta.trim(),
        'idRuta': _iaViewModel.idRutaRecomendada?.toString() ?? '',
        'ruta': _iaViewModel.rutaRecomendada.trim(),
      });
    });

    _irAlFinal();
  }

  // ============================================================
  // MAPA
  // ============================================================

  void _mostrarRutaEnMapa(int idRuta, String nombreRuta) {
    Navigator.pop(
      context,
      {
        'mostrarRuta': true,
        'idRuta': idRuta,
        'nombreRuta': nombreRuta,
      },
    );
  }

  // ============================================================
  // SCROLL
  // ============================================================

  void _irAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // ============================================================
  // CARD DE RUTA
  // ============================================================

  Widget _construirCardRuta({
    required int idRuta,
    required String nombreRuta,
    bool recomendada = true,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _mostrarRutaEnMapa(
            idRuta,
            nombreRuta.isEmpty ? 'Ruta' : nombreRuta,
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.blue.shade100,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.directions_bus,
                    color: Colors.blue.shade700,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nombreRuta.isEmpty ? 'Ruta' : nombreRuta,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (recomendada)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                'RECOMENDADA',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            Icons.map_outlined,
                            size: 15,
                            color: Colors.blue.shade600,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Toca para marcar la ruta en el mapa',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Colors.blueAccent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // RESUMEN ACTUAL
  // ============================================================

  Widget _construirResumen() {
    final tieneRuta = _iaViewModel.idRutaRecomendada != null;
    final tieneDestino = _iaViewModel.destino.trim().isNotEmpty;
    final tieneHorario = _iaViewModel.horarioProximo.trim().isNotEmpty;
    final tieneOcupacion = _iaViewModel.ocupacion.trim().isNotEmpty;

    if (!tieneRuta &&
        !tieneDestino &&
        !tieneHorario &&
        !tieneOcupacion) {
      return const SizedBox.shrink();
    }

    // Solo la recomendada para una consulta normal.
    // Las alternativas aparecen solamente si el tipo es RUTA_ALTERNATIVA.
    final tipo = _iaViewModel.tipo.trim().toUpperCase();
    final mostrarAlternativas =
        tipo == 'RUTA_ALTERNATIVA' || tipo.contains('ALTERNATIVA');

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 5, 12, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: Colors.blue.shade700,
              ),
              const SizedBox(width: 8),
              Text(
                'Resumen',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (tieneDestino)
            _datoResumen(
              Icons.location_on,
              'Destino',
              _iaViewModel.destino,
            ),

          if (tieneHorario)
            _datoResumen(
              Icons.access_time,
              'Próximo horario',
              _iaViewModel.horarioProximo,
            ),

          if (tieneOcupacion)
            _datoResumen(
              Icons.people,
              'Ocupación',
              _iaViewModel.ocupacion,
            ),

          if (tieneRuta) ...[
            const SizedBox(height: 4),
            Text(
              mostrarAlternativas
                  ? 'Opciones de ruta'
                  : 'Ruta recomendada',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
            _construirCardRuta(
              idRuta: _iaViewModel.idRutaRecomendada!,
              nombreRuta: _iaViewModel.rutaRecomendada,
              recomendada: true,
            ),

            if (mostrarAlternativas)
              ..._iaViewModel.rutas
                  .whereType<Map>()
                  .where((ruta) {
                    final id = int.tryParse(
                      ruta['id']?.toString() ??
                          ruta['id_ruta']?.toString() ??
                          '',
                    );
                    return id != null && id != _iaViewModel.idRutaRecomendada;
                  })
                  .map((ruta) {
                    final id = int.tryParse(
                      ruta['id']?.toString() ??
                          ruta['id_ruta']?.toString() ??
                          '',
                    );
                    final nombre =
                        ruta['nombre']?.toString() ??
                            ruta['nombre_ruta']?.toString() ??
                            'Ruta';

                    if (id == null) return const SizedBox.shrink();

                    return _construirCardRuta(
                      idRuta: id,
                      nombreRuta: nombre,
                      recomendada: false,
                    );
                  }),
          ],
        ],
      ),
    );
  }

  Widget _datoResumen(
    IconData icono,
    String titulo,
    String valor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icono,
            size: 19,
            color: Colors.blue.shade700,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 14,
                ),
                children: [
                  TextSpan(
                    text: '$titulo: ',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(text: valor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MENSAJE
  // ============================================================

  Widget _construirMensaje(Map<String, dynamic> mensaje) {
    final esUsuario = mensaje['tipo'] == 'usuario';
    final idRuta = int.tryParse(
      mensaje['idRuta']?.toString() ?? '',
    );
    final nombreRuta = mensaje['ruta']?.toString().trim() ?? '';

    return Align(
      alignment: esUsuario
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        decoration: BoxDecoration(
          color: esUsuario ? Colors.blueAccent : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(esUsuario ? 18 : 4),
            bottomRight: Radius.circular(esUsuario ? 4 : 18),
          ),
          border: esUsuario
              ? null
              : Border.all(color: Colors.blue.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!esUsuario) ...[
                  const Icon(
                    Icons.auto_awesome,
                    size: 17,
                    color: Colors.blueAccent,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    mensaje['mensaje']?.toString() ?? '',
                    style: TextStyle(
                      color: esUsuario ? Colors.white : Colors.black87,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),

            // En conversaciones antiguas no tenemos el resumen completo,
            // pero sí podemos hacer clic en la ruta guardada.
            if (!esUsuario && idRuta != null)
              _construirCardRuta(
                idRuta: idRuta,
                nombreRuta: nombreRuta,
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final esNuevoChat = _iaViewModel.idConversacionActual == null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.auto_awesome),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                esNuevoChat
                    ? 'Asistente IA'
                    : _iaViewModel.tituloConversacionActual,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Conversaciones',
            onPressed: _iaViewModel.loading
                ? null
                : _abrirHistorial,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Nuevo chat',
            onPressed: _iaViewModel.loading ? null : _nuevoChat,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _cargandoConversacion
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _mensajes.isEmpty
                      ? _construirInicio()
                      : ListView(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                          children: [
                            ..._mensajes.map(_construirMensaje),

                            if (_iaViewModel.loading)
                              const Padding(
                                padding: EdgeInsets.fromLTRB(5, 5, 5, 12),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      'Procesando consulta...',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),

                            if (!_iaViewModel.loading)
                              _construirResumen(),
                          ],
                        ),
            ),
            _construirEntrada(),
          ],
        ),
      ),
    );
  }

  Widget _construirInicio() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 38,
                color: Colors.blueAccent,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Hola 👋',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Soy tu asistente de transporte.\n\n'
              'Pregúntame por rutas, horarios, paradas o alternativas.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _sugerencia('¿Qué bus me lleva al centro?'),
                _sugerencia('¿Cuál es la parada más cercana?'),
                _sugerencia('¿A qué hora pasa el próximo bus?'),
                _sugerencia('¿Hay una ruta alternativa?'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sugerencia(String texto) {
    return ActionChip(
      label: Text(texto),
      onPressed: () {
        _controller.text = texto;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: _controller.text.length),
        );
      },
    );
  }

  Widget _construirEntrada() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 5,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              enabled:
                  !_iaViewModel.loading && !_cargandoConversacion,
              textInputAction: TextInputAction.send,
              minLines: 1,
              maxLines: 4,
              onSubmitted: (_) => _enviarMensaje(),
              decoration: InputDecoration(
                hintText: 'Escribe tu pregunta...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                contentPadding: const EdgeInsets.symmetric(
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
                _iaViewModel.loading || _cargandoConversacion
                    ? null
                    : _enviarMensaje,
            child: _iaViewModel.loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
