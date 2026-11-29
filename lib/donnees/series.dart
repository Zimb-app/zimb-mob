// Saisons d'une série (streaming) : ce que publie le relevé tv dans
// `details.recence` (nombre de saisons, dernier et prochain épisode, date de
// chaque saison), et si la sortie est récente, avec les seuils de
// tv.zimb.app : série lancée depuis moins d'un an, nouvelle saison (la 2ᵉ
// ou plus) dont un épisode est sorti depuis moins de 60 jours.

import '../outils/dates.dart';
import 'modeles.dart';

/// Une saison : numéro, date de son premier épisode (`null` : pas encore
/// annoncée), nombre d'épisodes.
class Saison {
  const Saison(this.numero, this.date, this.episodes);
  final int numero;
  final DateTime? date;
  final int? episodes;
}

/// Un épisode repéré par sa saison et son numéro.
class Episode {
  const Episode(this.date, this.saison, this.numero);
  final DateTime date;
  final int? saison;
  final int? numero;

  /// « saison 4, épisode 8 ».
  String get libelle => [if (saison != null) 'saison $saison', if (numero != null) 'épisode $numero'].join(', ');
}

class SaisonsSerie {
  const SaisonsSerie({this.nombre, this.lancee, this.dernier, this.prochain, this.saisons = const []});

  /// Nombre de saisons (TMDB).
  final int? nombre;

  /// Première diffusion.
  final DateTime? lancee;
  final Episode? dernier;
  final Episode? prochain;

  /// Saisons connues, dans l'ordre (épisodes spéciaux exclus).
  final List<Saison> saisons;

  static const joursSerieRecente = 365;
  static const joursSaisonRecente = 60;

  /// `null` pour un film ou une série sans `details.recence`.
  static SaisonsSerie? de(ZimbElement e) {
    if (e.type != 'serie') return null;
    final r = e.details['recence'];
    if (r is! Map) return null;
    int? entier(Object? v) => v is int ? v : null;
    Episode? episode(Object? date, Object? saison, Object? numero) {
      final d = lireDate(date is String ? date : null);
      return d == null ? null : Episode(d, entier(saison), entier(numero));
    }

    final p = r['prochain'];
    return SaisonsSerie(
      nombre: entier(r['nb_saisons']),
      lancee: lireDate(r['date'] is String ? r['date'] as String : e.details['date_sortie'] as String?),
      dernier: episode(r['dernier_episode'], r['saison'], r['episode']),
      prochain: p is Map ? episode(p['date'], p['saison'], p['episode']) : null,
      saisons: [
        for (final s in (r['saisons'] is List ? r['saisons'] as List : const []).whereType<Map>())
          if (s['numero'] is int && (s['numero'] as int) >= 1)
            Saison(
              s['numero'] as int,
              lireDate(s['date'] is String ? s['date'] as String : null),
              entier(s['episodes']),
            ),
      ]..sort((a, b) => a.numero.compareTo(b.numero)),
    );
  }

  /// « 4 saisons », « 1 saison ».
  String? get libelleNombre {
    final n = nombre ?? (saisons.isEmpty ? null : saisons.length);
    return n == null || n < 1 ? null : '$n ${n > 1 ? 'saisons' : 'saison'}';
  }

  /// Sortie récente ou annoncée : « Saison 5 le 12 déc. » (premier épisode
  /// annoncé), « Nouvelle saison 4 », « Nouvelle série » ; `null` sinon.
  String? recente(DateTime maintenant) {
    final p = prochain;
    if (p != null && p.numero == 1 && p.date.isAfter(maintenant)) {
      return p.saison == null || p.saison == 1
          ? 'Arrive le ${dateCourte(p.date)}'
          : 'Saison ${p.saison} le ${dateCourte(p.date)}';
    }
    final d = dernier;
    if (d != null &&
        (d.saison ?? 0) >= 2 &&
        !d.date.isAfter(maintenant) &&
        maintenant.difference(d.date).inDays < joursSaisonRecente) {
      return 'Nouvelle saison ${d.saison}';
    }
    final l = lancee;
    if (l != null && !l.isAfter(maintenant) && maintenant.difference(l).inDays < joursSerieRecente) {
      return 'Nouvelle série';
    }
    return null;
  }
}
