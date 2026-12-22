import 'dart:io';

import 'package:app/services/memoire_reseau.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sans réseau, l'app ressert la dernière réponse d'une fonction de la
/// base qui ne fait que lire (`fonctionsDeLecture`,
/// `services/memoire_reseau.dart`) ; resservir une fonction qui écrit
/// ferait croire à un geste enregistré. Chaque fonction appelée par l'app
/// est donc classée, et le classement suit sa migration : une lecture est
/// `stable` (Postgres lui refuse toute écriture), une écriture ne l'est
/// pas.
void main() {
  final appelees = <String>{};
  for (final fichier
      in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
    final source = fichier.readAsStringSync();
    for (final m in RegExp(
      r"\.rpc(?:<[^(]*>)?\(\s*'([a-z_]+)'",
    ).allMatches(source)) {
      appelees.add(m.group(1)!);
    }
  }

  /// La volatilité de [nom] dans la dernière migration qui le crée.
  String? volatilite(String nom) {
    final migrations =
        Directory('../supabase/migrations')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.sql'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    String? derniere;
    final debut = RegExp(
      'create (or replace )?function public\\.$nom\\(',
      caseSensitive: false,
    );
    for (final f in migrations) {
      final sql = f.readAsStringSync();
      for (final m in debut.allMatches(sql)) {
        final corps = sql.indexOf(RegExp(r'\bas\s+\$'), m.end);
        final entete = sql.substring(m.end, corps < 0 ? sql.length : corps);
        derniere =
            RegExp(
              r'^\s*(stable|immutable|volatile)\b',
              multiLine: true,
              caseSensitive: false,
            ).firstMatch(entete)?.group(1)?.toLowerCase() ??
            'volatile';
      }
    }
    return derniere;
  }

  test('le balayage voit les fonctions de la base', () {
    expect(appelees, contains('fil_du_reseau'));
    expect(appelees.length, greaterThan(10));
  });

  test('chaque fonction appelée est classée : lecture ou écriture', () {
    final nonClassees = appelees
        .where(
          (n) =>
              !fonctionsDeLecture.contains(n) &&
              !fonctionsQuiEcrivent.contains(n),
        )
        .toList();
    expect(
      nonClassees,
      isEmpty,
      reason:
          'Ajouter ces fonctions à fonctionsDeLecture (si elles sont '
          '`stable`) ou à fonctionsQuiEcrivent, dans '
          'lib/services/memoire_reseau.dart.',
    );
  });

  test('une lecture est stable dans sa migration, une écriture non', () {
    final fautes = <String>[];
    for (final nom in fonctionsDeLecture) {
      final v = volatilite(nom);
      if (v == null) {
        fautes.add('$nom : introuvable dans les migrations');
      } else if (v == 'volatile') {
        fautes.add('$nom : $v, alors qu’elle est gardée comme une lecture');
      }
    }
    for (final nom in fonctionsQuiEcrivent) {
      final v = volatilite(nom);
      if (v != null && v != 'volatile') {
        fautes.add('$nom : $v, alors qu’elle est classée comme écriture');
      }
    }
    expect(fautes, isEmpty);
  });

  test('aucune fonction classée n’a disparu de l’app', () {
    expect(
      {...fonctionsDeLecture, ...fonctionsQuiEcrivent}.difference(appelees),
      isEmpty,
      reason:
          'Retirer de lib/services/memoire_reseau.dart ce que l’app '
          'n’appelle plus.',
    );
  });
}
