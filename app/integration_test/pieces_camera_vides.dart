import 'package:app/ecrans/ecran_camera.dart';
import 'package:flutter/material.dart';

/// La caméra seule, pour la regarder sans la finalisation posée dessus :
/// ni flèche de retour, ni lieu, ni emojis, ni « Publier ».
final PiecesCamera piecesCameraVides = (
  enHautAGauche: const SizedBox.shrink(),
  enHautADroite: const SizedBox.shrink(),
  dessus: const SizedBox.shrink(),
  boutonPrincipal: (_, _) => const SizedBox.shrink(),
);
