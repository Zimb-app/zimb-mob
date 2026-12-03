// Modèles lus depuis l'index commun (https://api.zimb.app/v1/index.json) et
// depuis les catalogues de forme commune (v1/element.schema.json).
//
// Règle de version de l'API : au sein de v1, des champs peuvent s'ajouter,
// jamais disparaître. Chaque lecture tolère donc les champs absents.

import 'dart:ui' show Color;

/// Lit une couleur « #RRGGBB » ; [defaut] si la valeur est absente ou mal formée.
Color couleurHex(Object? hex, Color defaut) {
  if (hex is! String) return defaut;
  final h = hex.replaceFirst('#', '');
  if (h.length != 6) return defaut;
  final v = int.tryParse(h, radix: 16);
  return v == null ? defaut : Color(0xFF000000 | v);
}

String? _texte(Object? v) => v is String && v.isNotEmpty ? v : null;

List<String> _textes(Object? v) => v is List ? v.whereType<String>().toList() : const [];

Map<String, dynamic> _objet(Object? v) => v is Map ? v.cast<String, dynamic>() : const {};

class ZimbIndex {
  ZimbIndex({
    required this.nom,
    required this.description,
    required this.fuseau,
    required this.categories,
    required this.types,
    required this.couleurs,
    required this.brut,
  });

  final String nom;
  final String description;
  final String fuseau;
  final List<Categorie> categories;
  final Map<String, TypeLibelle> types;
  final CouleursBase couleurs;
  final Map<String, dynamic> brut;

  factory ZimbIndex.fromJson(Map<String, dynamic> j) => ZimbIndex(
    nom: _texte(j['nom']) ?? 'Zimb',
    description: _texte(j['description']) ?? '',
    fuseau: _texte(j['fuseau']) ?? 'Pacific/Noumea',
    categories: (j['categories'] is List ? j['categories'] as List : [])
        .whereType<Map>()
        .map((c) => Categorie.fromJson(c.cast<String, dynamic>()))
        .toList(),
    types: _objet(j['types']).map((k, v) => MapEntry(k, TypeLibelle.fromJson(_objet(v), k))),
    couleurs: CouleursBase.fromJson(_objet(j['couleurs'])),
    brut: j,
  );

  Categorie? categorie(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Catégorie d'un élément, d'après le préfixe de son id (« tv:… »).
  Categorie? categorieDe(String elementId) => categorie(elementId.split(':').first);

  String nomType(String type) => types[type]?.nom ?? type;
}

class TypeLibelle {
  const TypeLibelle(this.nom, this.pluriel);
  final String nom;
  final String pluriel;

  factory TypeLibelle.fromJson(Map<String, dynamic> j, String id) =>
      TypeLibelle(_texte(j['nom']) ?? id, _texte(j['pluriel']) ?? id);
}

/// Mode de couleur courant, posé par l'application d'après le thème (clair
/// ou sombre, selon le système). Les couleurs de base et de catégorie s'y
/// résolvent : un écran n'a pas à connaître le mode.
abstract final class Teinte {
  static bool sombre = false;

  /// Couleurs de l'index (`couleurs`), ou celles de DESIGN.md par défaut.
  static CouleursBase base = const CouleursBase();

  static Palette get palette => sombre ? base.sombre : base.clair;
}

/// Une palette « papier et encre » (DESIGN.md, « Colors ») pour un mode.
class Palette {
  const Palette({
    required this.papier,
    required this.encre,
    required this.gris,
    required this.filet,
    required this.vignette,
    required this.dispo,
    required this.absent,
    required this.aVerifier,
    required this.fondDispo,
    required this.fondAbsent,
    required this.fondAVerifier,
  });

  /// Fond de toutes les pages ; texte, titres, filets de rubrique, boutons.
  final Color papier, encre;

  /// Gris note (métadonnées, compteurs), filet entre deux éléments, place
  /// d'une image absente.
  final Color gris, filet, vignette;

  /// États de disponibilité en Nouvelle-Calédonie, réservés à cet usage.
  final Color dispo, absent, aVerifier;

  /// Fonds pâles des états (anciens badges ; DESIGN.md n'en met plus).
  final Color fondDispo, fondAbsent, fondAVerifier;

  static const Palette clairParDefaut = Palette(
    papier: Color(0xFFFFFCF0),
    encre: Color(0xFF100F0F),
    gris: Color(0xFF6F6E69),
    filet: Color(0xFFE6E4D9),
    vignette: Color(0xFFF2F0E5),
    dispo: Color(0xFF536907),
    absent: Color(0xFFAF3029),
    aVerifier: Color(0xFF8E6B01),
    fondDispo: Color(0xFFEDEECF),
    fondAbsent: Color(0xFFFFE1D5),
    fondAVerifier: Color(0xFFFAEEC6),
  );

  static const Palette sombreParDefaut = Palette(
    papier: Color(0xFF100F0F),
    encre: Color(0xFFE6E4D9),
    gris: Color(0xFF9F9D96),
    filet: Color(0xFF343331),
    vignette: Color(0xFF1C1B1A),
    dispo: Color(0xFF879A39),
    absent: Color(0xFFE8705F),
    aVerifier: Color(0xFFD0A215),
    fondDispo: Color(0xFF1A1E0C),
    fondAbsent: Color(0xFF261312),
    fondAVerifier: Color(0xFF241E08),
  );

  factory Palette.fromJson(Map<String, dynamic> j, Palette d) {
    final nc = _objet(j['dispo_nc']);
    Color texte(Object? v, Color defaut) => v is List && v.isNotEmpty ? couleurHex(v[0], defaut) : defaut;
    Color fond(Object? v, Color defaut) => v is List && v.length > 1 ? couleurHex(v[1], defaut) : defaut;
    return Palette(
      papier: couleurHex(j['fond'], d.papier),
      encre: couleurHex(j['encre'], d.encre),
      gris: couleurHex(j['encre_douce'], d.gris),
      filet: couleurHex(j['filet'], d.filet),
      vignette: couleurHex(j['piste'], d.vignette),
      dispo: texte(nc['oui'], d.dispo),
      absent: texte(nc['non'], d.absent),
      aVerifier: texte(nc['inconnu'], d.aVerifier),
      fondDispo: fond(nc['oui'], d.fondDispo),
      fondAbsent: fond(nc['non'], d.fondAbsent),
      fondAVerifier: fond(nc['inconnu'], d.fondAVerifier),
    );
  }
}

/// Couleurs communes de l'index (`couleurs`, et `couleurs.sombre` pour le
/// mode sombre). Les valeurs par défaut sont celles de DESIGN.md.
///
/// Un index sans `couleurs.sombre` est antérieur à DESIGN.md (sable, encre
/// océan) : ses couleurs sont ignorées et celles de DESIGN.md s'appliquent,
/// pour que l'appli garde la même identité.
class CouleursBase {
  const CouleursBase({
    this.clair = Palette.clairParDefaut,
    this.sombre = Palette.sombreParDefaut,
    this.lagon = const Color(0xFF20B2AA),
  });

  final Palette clair, sombre;

  /// Le point du logo, et rien d'autre.
  final Color lagon;

  Palette get courante => Teinte.sombre ? sombre : clair;

  // Anciens noms, résolus dans le mode courant.
  Color get fond => courante.papier;
  Color get surface => courante.papier;
  Color get piste => courante.vignette;
  Color get encre => courante.encre;
  Color get encreDouce => courante.gris;
  Color get filet => courante.filet;

  /// (texte, fond) des états NC.
  (Color, Color) get dispoOui => (courante.dispo, courante.fondDispo);
  (Color, Color) get dispoNon => (courante.absent, courante.fondAbsent);
  (Color, Color) get dispoInconnu => (courante.aVerifier, courante.fondAVerifier);

  factory CouleursBase.fromJson(Map<String, dynamic> j) {
    final sombre = j['sombre'];
    if (sombre is! Map) return const CouleursBase();
    return CouleursBase(
      clair: Palette.fromJson(j, Palette.clairParDefaut),
      sombre: Palette.fromJson(sombre.cast<String, dynamic>(), Palette.sombreParDefaut),
      lagon: couleurHex(j['lagon'], const Color(0xFF20B2AA)),
    );
  }
}

/// Couleurs de catégorie de DESIGN.md (claire, sombre), pour un index qui ne
/// porte pas encore `couleur_sombre`.
const Map<String, (Color, Color)> couleursCategoriesParDefaut = {
  'tv': (Color(0xFF5E409D), Color(0xFF8B7EC8)),
  'play': (Color(0xFFA02F6F), Color(0xFFCE5D97)),
  'cine': (Color(0xFFBC5215), Color(0xFFDA702C)),
  'news': (Color(0xFF205EA6), Color(0xFF4385BE)),
};

class Categorie {
  Categorie({
    required this.id,
    required this.nom,
    required this.accroche,
    required this.site,
    required this.catalogue,
    required this.types,
    required this.couleurClaire,
    required this.couleurSombre,
    required this.icone,
    required this.frequence,
    required this.facettes,
    required this.tris,
    required this.synchronisation,
    required this.nouveautes,
    required this.brut,
    this.index,
    this.departs,
    this.seances,
    this.aLaUne,
    this.sujetsSemaine,
    this.fiche,
    this.element,
    this.attribution,
  });

  final String id;
  final String nom;
  final String accroche;
  final String site;
  final String? index;
  final String catalogue;
  final List<String> types;

  /// Couleur de la catégorie sur le papier clair et sur le papier sombre
  /// (4,5:1 au moins : on peut écrire du texte avec).
  final Color couleurClaire, couleurSombre;

  /// La couleur de la catégorie dans le mode courant : un trait, un
  /// surtitre, un chiffre (jamais un fond pleine largeur).
  Color get encre => Teinte.sombre ? couleurSombre : couleurClaire;

  /// Ancien accent des dégradés : la même couleur (DESIGN.md n'a plus de dégradé).
  Color get accent => encre;

  /// Ancien fond « doux » des puces et icônes : le fond de vignette neutre.
  Color get doux => Teinte.palette.vignette;

  /// Nom Material Symbols (`live_tv`, `movie`…).
  final String icone;
  final String frequence;
  final List<Facette> facettes;
  final List<Tri> tris;
  final ModeSynchro synchronisation;
  final String? nouveautes;
  final String? departs;
  final String? seances;

  /// news : « En ce moment » (classement des dernières heures) et sujets de la semaine.
  final String? aLaUne, sujetsSemaine;

  /// Modèles d'URL avec `<slug>` : fiche web et endpoint JSON d'un élément.
  final String? fiche, element;
  final Attribution? attribution;
  final Map<String, dynamic> brut;

  factory Categorie.fromJson(Map<String, dynamic> j) {
    final attribution = _objet(j['attribution']);
    final id = _texte(j['id']) ?? '?';
    // Un index qui porte `couleur_sombre` a les couleurs de DESIGN.md ; un
    // index plus ancien a des tons vifs, remplacés par ceux de DESIGN.md.
    final nouvelles = j['couleur_sombre'] is String;
    final defaut = couleursCategoriesParDefaut[id];
    final claire = nouvelles || defaut == null
        ? couleurHex(j['couleur_encre'] ?? j['couleur'], defaut?.$1 ?? Palette.clairParDefaut.encre)
        : defaut.$1;
    final sombre = nouvelles ? couleurHex(j['couleur_sombre'], defaut?.$2 ?? claire) : (defaut?.$2 ?? claire);
    return Categorie(
      id: id,
      nom: _texte(j['nom']) ?? _texte(j['id']) ?? '?',
      accroche: _texte(j['accroche']) ?? '',
      site: _texte(j['site']) ?? 'https://zimb.app',
      index: _texte(j['index']),
      catalogue: _texte(j['catalogue']) ?? '',
      types: _textes(j['types']),
      couleurClaire: claire,
      couleurSombre: sombre,
      icone: _texte(j['icone']) ?? 'category',
      frequence: _texte(j['frequence']) ?? '',
      facettes: (j['facettes'] is List ? j['facettes'] as List : [])
          .whereType<Map>()
          .map((f) => Facette.fromJson(f.cast<String, dynamic>()))
          .toList(),
      tris: (j['tris'] is List ? j['tris'] as List : [])
          .whereType<Map>()
          .map((t) => Tri.fromJson(t.cast<String, dynamic>()))
          .toList(),
      synchronisation: ModeSynchro.fromJson(_objet(j['synchronisation'])),
      nouveautes: _texte(j['nouveautes']),
      departs: _texte(j['departs']),
      seances: _texte(j['seances']),
      aLaUne: _texte(j['a_la_une']),
      sujetsSemaine: _texte(j['sujets_de_la_semaine']),
      fiche: _texte(j['fiche']),
      element: _texte(j['element']),
      attribution: attribution.isEmpty ? null : Attribution.fromJson(attribution),
      brut: j,
    );
  }

  Facette? facette(String id) {
    for (final f in facettes) {
      if (f.id == id) return f;
    }
    return null;
  }

  String get domaine => site.replaceFirst(RegExp(r'^https?://'), '');
}

class Facette {
  const Facette({required this.id, required this.nom, required this.champ, this.valeurs = const {}});

  final String id;
  final String nom;

  /// Chemin pointé, `[]` pour parcourir une liste (`details.plateformes[].nom`).
  final String champ;

  /// Libellés des valeurs, quand l'index les donne.
  final Map<String, String> valeurs;

  factory Facette.fromJson(Map<String, dynamic> j) => Facette(
    id: _texte(j['id']) ?? '?',
    nom: _texte(j['nom']) ?? _texte(j['id']) ?? '?',
    champ: _texte(j['champ']) ?? '',
    valeurs: _objet(j['valeurs']).map((k, v) => MapEntry(k, v is String ? v : '$v')),
  );

  String libelle(String valeur) => valeurs[valeur] ?? valeur;
}

class Tri {
  const Tri({required this.id, required this.nom, required this.champ, this.croissant = false});

  final String id;
  final String nom;
  final String champ;
  final bool croissant;

  factory Tri.fromJson(Map<String, dynamic> j) => Tri(
    id: _texte(j['id']) ?? '?',
    nom: _texte(j['nom']) ?? _texte(j['id']) ?? '?',
    champ: _texte(j['champ']) ?? 'date',
    croissant: j['ordre'] == 'asc',
  );
}

class ModeSynchro {
  const ModeSynchro({required this.mode, this.manifeste, this.changements});

  /// « manifeste » (fichiers statiques : tv, play, cine) ou « curseur » (news).
  final String mode;
  final String? manifeste;
  final String? changements;

  factory ModeSynchro.fromJson(Map<String, dynamic> j) => ModeSynchro(
    mode: _texte(j['mode']) ?? 'catalogue',
    manifeste: _texte(j['manifeste']),
    changements: _texte(j['changements']),
  );

  bool get parManifeste => mode == 'manifeste' && manifeste != null;
  bool get parCurseur => mode == 'curseur' && changements != null;
}

/// Mention d'une source (`attribution`). Quand [obligatoire] vaut `true`,
/// l'application doit l'afficher (TMDB : logo et phrase exigés).
class Attribution {
  const Attribution({required this.texte, this.logo, this.lien, this.obligatoire = false});

  final String texte;
  final String? logo;
  final String? lien;
  final bool obligatoire;

  factory Attribution.fromJson(Map<String, dynamic> j) => Attribution(
    texte: _texte(j['texte']) ?? '',
    logo: _texte(j['logo']),
    lien: _texte(j['lien']),
    obligatoire: j['obligatoire'] == true,
  );
}

class Media {
  const Media({required this.type, required this.id, this.titre, this.langue});

  final String type;
  final String id;
  final String? titre;
  final String? langue;

  factory Media.fromJson(Map<String, dynamic> j) => Media(
    type: _texte(j['type']) ?? '',
    id: '${j['id'] ?? ''}',
    titre: _texte(j['titre']),
    langue: _texte(j['langue']),
  );

  bool get youtube => type == 'youtube' && id.isNotEmpty;
}

/// Un élément de catalogue, dans la forme commune.
class ZimbElement {
  ZimbElement(this.json);

  /// Le JSON tel que publié : c'est lui qui est stocké en local.
  final Map<String, dynamic> json;

  factory ZimbElement.fromJson(Map<String, dynamic> j) => ZimbElement(j);

  String get id => '${json['id'] ?? ''}';

  /// Préfixe de l'id (`tv`, `play`, `cine`, `news`), ou le champ `projet`
  /// des réponses de recherche.
  String get projet => _texte(json['projet']) ?? id.split(':').first;
  String get type => _texte(json['type']) ?? '';
  String get titre => _texte(json['titre']) ?? 'Sans titre';
  String? get sousTitre => _texte(json['sous_titre']);
  String? get description => _texte(json['description']);
  String? get image => _texte(json['image']);
  String? get url => _texte(json['url']);
  String? get page => _texte(json['page']);
  String? get api => _texte(json['api']);
  String? get action => _texte(json['action']);
  List<String> get etiquettes => _textes(json['etiquettes']);

  /// `true` vérifié disponible en NC, `false` vérifié absent, `null` non
  /// vérifié ou sans objet.
  bool? get dispoNc => json['dispo_nc'] is bool ? json['dispo_nc'] as bool : null;
  String? get date => _texte(json['date']);
  double? get note => json['note'] is num ? (json['note'] as num).toDouble() : null;
  Map<String, dynamic> get details => _objet(json['details']);

  /// Versions légères (WebP) des images, hébergées par zimb
  /// (`details.images` : `carre` 480 × 480, `portrait` 600 px de large,
  /// `paysage` 1024 px de large) ; vide quand l'élément n'en a pas. À
  /// préférer aux images d'origine, bien plus lourdes.
  Map<String, String> get images => {
    for (final i in _objet(details['images']).entries)
      if (i.value is String && (i.value as String).startsWith('http')) i.key: i.value as String,
  };

  List<Media> get medias => (json['medias'] is List ? json['medias'] as List : [])
      .whereType<Map>()
      .map((m) => Media.fromJson(m.cast<String, dynamic>()))
      .toList();

  /// Élément complet (catalogue, journal ou endpoint) ou version courte
  /// (nouveautés, recherche : sans `details`).
  bool get complet => json['details'] is Map;

  @override
  bool operator ==(Object other) => other is ZimbElement && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Une arrivée de `nouveautes.json` (ou une histoire apparue, pour news).
class Nouveaute {
  const Nouveaute({required this.ajouteLe, required this.element});

  final DateTime ajouteLe;
  final ZimbElement element;

  static Nouveaute? fromJson(Map<String, dynamic> j) {
    final quand = DateTime.tryParse('${j['ajoute_le'] ?? ''}');
    final e = j['element'];
    if (quand == null || e is! Map) return null;
    return Nouveaute(ajouteLe: quand, element: ZimbElement(e.cast<String, dynamic>()));
  }
}

/// Un titre parti d'une plateforme (`departs.json` de tv).
class Depart {
  const Depart({required this.titre, required this.plateforme, required this.date});

  final String titre;
  final String plateforme;

  /// Date de départ (AAAA-MM-JJ).
  final String date;

  static Depart? fromJson(Map<String, dynamic> j) {
    final date = _texte(j['date_depart']);
    if (date == null) return null;
    return Depart(titre: _texte(j['titre']) ?? 'Titre inconnu', plateforme: _texte(j['plateforme']) ?? '', date: date);
  }
}

/// Un sujet de la semaine (news) : valeur de la facette `sujet`, portée par
/// plusieurs histoires.
class SujetSemaine {
  const SujetSemaine({required this.tag, required this.histoires, required this.jours});
  final String tag;
  final int histoires, jours;

  static SujetSemaine? fromJson(Map<String, dynamic> j) {
    final tag = _texte(j['tag']);
    if (tag == null) return null;
    return SujetSemaine(
      tag: tag,
      histoires: j['n_threads'] is int ? j['n_threads'] as int : 0,
      jours: j['n_days'] is int ? j['n_days'] as int : 0,
    );
  }
}
