import 'package:flutter/material.dart';
import '../../services/notificacion_service.dart';

class NotificacionesScreen extends StatelessWidget {
  final String token;
  final NotificacionService notificacionService;

  const NotificacionesScreen({
    super.key,
    required this.token,
    required this.notificacionService,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Notificaciones',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: ValueListenableBuilder<List<dynamic>>(
        valueListenable: notificacionService.notificaciones,
        builder: (context, lista, _) {
          if (lista.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none,
                      size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Sin notificaciones',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: lista.length,
            itemBuilder: (context, i) {
              final n = lista[i];
              final leido = n['leido'] == true;
              final idNotif = n['id_notificacion'];

              return GestureDetector(
                onTap: () {
                  if (!leido) {
                    notificacionService.marcarLeida(idNotif, token);
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: leido
                          ? Colors.black12
                          : const Color(0xFF6C63FF),
                      width: leido ? 0.5 : 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: leido
                              ? const Color(0xFFF0F0F0)
                              : const Color(0xFFEEEDFE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          leido
                              ? Icons.notifications_none
                              : Icons.notifications_active_outlined,
                          color: leido
                              ? Colors.grey
                              : const Color(0xFF6C63FF),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!leido)
                              Container(
                                margin: const EdgeInsets.only(bottom: 4),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEEDFE),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text('Nueva',
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF534AB7),
                                        fontWeight: FontWeight.w500)),
                              ),
                            Text(
                              n['mensaje'] ?? '',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: leido
                                    ? FontWeight.normal
                                    : FontWeight.w500,
                                color: const Color(0xFF2D2D2D),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              n['fecha'] ?? '',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      if (!leido)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6C63FF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}