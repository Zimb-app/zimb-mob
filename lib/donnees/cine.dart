// Séances de cinéma : `seances.json` de cine (toutes les séances de la
// semaine ; le catalogue n'en donne que les prochaines).

import '../outils/dates.dart';
import 'modeles.dart';

class Cinema {
  const Cinema({required this.code, required this.nom, this.lieu, this.site});
  final String code;
  final String nom;
  final String? lieu;
  final String? site;

  /// Nom court pour les cartes : « Cinécity », « Origin ».
  String get court => nom.replaceAll(RegExp(r'\s+cin[ée]ma$', caseSensitive: false), '');
}

class Seance {
  const Seance({
    required this.film,
    required this.cinema,
    required this.debut,
    required this.debutTexte,
    this.version,
    this.options = const [],
    this.salle,
    this.prixXpf,
  });

  final int film;
  final String cinema;
  final DateTime debut;

  /// Heure de Nouméa telle que publiée (« 2026-11-29T20:30 »).
  final String debutTexte;
  final String? version;
  final List<String> options;
  final String? salle;
  final int? prixXpf;

  String get jour => debutTexte.length >= 10 ? debutTexte.substring(0, 10) : jourNoumea(debut);
  String get heure => debutTexte.length >= 16 ? debutTexte.substring(11, 16) : heureNoumea(debut);

  static Seance? fromJson(Map<String, dynamic> j) {
    final texte = j['debut'] is String ? j['debut'] as String : null;
    final debut = lireDate(texte);
    if (debut == null || j['film'] is! int) return null;
    return Seance(
      film: j['film'] as int,
      cinema: '${j['cinema'] ?? ''}',
      debut: debut,
      debutTexte: texte!,
      version: j['version'] is String ? j['version'] as String : null,
      options: j['options'] is List ? (j['options'] as List).whereType<String>().toList() : const [],
      salle: j['salle'] is String ? j['salle'] as String : null,
      prixXpf: j['prix_xpf'] is num ? (j['prix_xpf'] as num).round() : null,
    );
  }
}

class SeancesCine {
  SeancesCine({required this.cinemas, required this.parFilm, this.maj});

  final Map<String, Cinema> cinemas;
  final Map<int, List<Seance>> parFilm;
  final String? maj;

  factory SeancesCine.fromJson(Map<String, dynamic> j) {
    final cinemas = <String, Cinema>{};
    if (j['cinemas'] is Map) {
      (j['cinemas'] as Map).forEach((k, v) {
        if (v is Map) {
          cinemas['$k'] = Cinema(
            code: '$k',
            nom: '${v['nom'] ?? k}',
            lieu: v['lieu'] is String ? v['lieu'] as String : null,
            site: v['site'] is String ? v['site'] as String : null,
          );
        }
      });
    }
    final parFilm = <int, List<Seance>>{};
    if (j['seances'] is List) {
      for (final s in (j['seances'] as List).whereType<Map>()) {
        final seance = Seance.fromJson(s.cast<String, dynamic>());
        if (seance != null) {
          parFilm.putIfAbsent(seance.film, () => []).add(seance);
        }
      }
    }
    for (final l in parFilm.values) {
      l.sort((a, b) => a.debut.compareTo(b.debut));
    }
    return SeancesCine(cinemas: cinemas, parFilm: parFilm, maj: j['maj'] as String?);
  }

  /// Séances d'un film du catalogue (`details.film`) ; à défaut de
  /// seances.json, ses `prochaines_seances`.
  static List<Seance> duFilm(ZimbElement e, SeancesCine? s) {
    final film = e.details['film'];
    if (s != null && film is int && s.parFilm.containsKey(film)) {
      return s.parFilm[film]!;
    }
    final prochaines = e.details['prochaines_seances'];
    if (prochaines is! List) return const [];
    return [
      for (final p in prochaines.whereType<Map>())
        ?Seance.fromJson({...p.cast<String, dynamic>(), 'film': film is int ? film : -1}),
    ];
  }

  Cinema cinema(String code) => cinemas[code] ?? Cinema(code: code, nom: _nomsParDefaut[code] ?? code);

  static const _nomsParDefaut = {'cc': 'Cinécity', 'or': 'Origin cinéma'};
}
