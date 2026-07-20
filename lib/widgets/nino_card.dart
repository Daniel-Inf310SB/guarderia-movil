import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class NinoCard extends StatelessWidget {
  final Map<String, dynamic> nino;
  final VoidCallback onTap;

  const NinoCard({
    super.key,
    required this.nino,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nombre = nino['nombre'] ?? 'Sin nombre';
    final edad   = nino['edad']   ?? 0;
    final foto   = nino['foto'];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Foto ───────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: foto != null && foto.toString().isNotEmpty
                  ? CachedNetworkImage(
                imageUrl: foto,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                placeholder: (context, url) => _avatarDefault(),
                errorWidget: (context, url, error) => _avatarDefault(),
              )
                  : _avatarDefault(),
            ),
            const SizedBox(width: 16),

            // ── Info ───────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$edad ${edad == 1 ? 'año' : 'años'}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),

            // ── Flecha ─────────────────────────────────
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarDefault() {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFFEEEDFE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.child_care,
        size: 32,
        color: Color(0xFF6C63FF),
      ),
    );
  }
}