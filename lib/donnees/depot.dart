// Dépôt central de l'application : l'index, les catalogues locaux, les
// nouveautés de la semaine, les séances et les favoris. Affiche d'abord ce
// qui est en local (hors ligne), puis synchronise.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'cache_images.dart';
import 'champs.dart';
import 'cine.dart';
import 'magasin.dart';
import 'modeles.dart';
import 'synchro.dart';
import 'visites.dart';

class EtatCategorie {
  const EtatCategorie({this.enCours = false, this.erreur, this.local = const EtatLocal()});
  final bool enCours;
  final String? erreur;
  final EtatLocal local;

  EtatCategorie avec({bool? enCours, String? erreur, bool effacerErreur = false, EtatLocal? local}) => EtatCategorie(
    enCours: enCours ?? this.enCours,
    erreur: effacerErreur ? null : (erreur ?? this.erreur),
    local: local ?? this.local,
  );
}

class Depot extends ChangeNotifier {
  Depot({required this.api, required this.magasin, required this.visites, DateTime Function()? horloge})
    : _maintenant = horloge ?? DateTime.now,
      synchro = Synchro(api, magasin, horloge: horloge);

  final ZimbApi api;
  final Magasin magasin;
  final Visites visites;
  final Synchro synchro;
  final DateTime Function() _maintenant;

  ZimbIndex? index;
  String? erreurIndex;
  bool _demarre = false;
  bool get pret => index != null;

  final Map<String, List<ZimbElement>> _elements = {};
  final Map<String, ZimbElement> _parId = {};
  final Map<String, EtatCategorie> etats = {};

  /// Nouveautés de la semaine par catégorie : absente pendant le chargement,
  /// `null` si indisponible.
  final Map<String, List<Nouveaute>?> nouveautes = {};
  List<Depart> departs = const [];
  SeancesCine? seances;

  /// news : « En ce moment » (éléments complets, avec `details.rang`) et sujets de la semaine.
  final Map<String, List<ZimbElement>> aLaUne = {};
  final Map<String, List<SujetSemaine>> sujets = {};

  /// Logo TMDB (SVG), gardé en local pour l'afficher hors ligne.
  String? logoTmdb;

  List<(String, Map<String, dynamic>)> _favoris = [];
  Future<void>? _rafraichissement;

  List<ZimbElement> elements(String projet) => _elements[projet] ?? const [];
  ZimbElement? element(String id) => _parId[id];
  EtatCategorie etat(String projet) => etats[projet] ?? const EtatCategorie();
  bool get synchronisationEnCours => etats.values.any((e) => e.enCours);

  Future<void> demarrer() async {
    if (_demarre) return;
    _demarre = true;
    await _chargerLocal();
    unawaited(rafraichir());
  }

  Future<void> _chargerLocal() async {
    final idx = await magasin.cache('index');
    if (idx != null) {
      try {
        index = ZimbIndex.fromJson((jsonDecode(idx) as Map).cast<String, dynamic>());
      } catch (_) {}
    }
    _favoris = await magasin.favoris();
    logoTmdb = await magasin.cache('logo:tv');
    final s = await magasin.cache('seances:cine');
    if (s != null) seances = _lireSeances(s);
    final d = await magasin.cache('departs:tv');
    if (d != null) departs = _lireDeparts(d);
    for (final c in index?.categories ?? const <Categorie>[]) {
      final u = await magasin.cache('a_la_une:${c.id}');
      if (u != null) aLaUne[c.id] = lireALaUne(u);
      final t = await magasin.cache('sujets:${c.id}');
      if (t != null) sujets[c.id] = lireSujets(t);
    }
    final cats = index?.categories ?? const <Categorie>[];
    await synchro.purgerPerimes(cats.map((c) => c.id));
    for (final c in cats) {
      await _rechargerProjet(c.id);
      final n = await magasin.cache('nouveautes:${c.id}');
      if (n != null) nouveautes[c.id] = _lireNouveautes(n);
      if (c.synchronisation.parCurseur) {
        nouveautes[c.id] = _nouveautesHistoires(c.id);
      }
    }
    notifyListeners();
  }

  Future<void> _rechargerProjet(String projet) async {
    final brut = await magasin.elements(projet);
    final liste = brut.map(ZimbElement.new).toList();
    _parId.removeWhere((id, e) => e.projet == projet);
    for (final e in liste) {
      _parId[e.id] = e;
    }
    _elements[projet] = liste;
    etats[projet] = etat(projet).avec(local: await magasin.etat(projet));
  }

  /// Relit l'index et synchronise toutes les catégories (en parallèle).
  Future<void> rafraichir() => _rafraichissement ??= _rafraichir().whenComplete(() => _rafraichissement = null);

  Future<void> _rafraichir() async {
    try {
      final brut = await api.lire(adresseIndex);
      index = ZimbIndex.fromJson(brut);
      erreurIndex = null;
      await magasin.ecrireCache('index', jsonEncode(brut));
    } on ErreurApi catch (e) {
      erreurIndex = index == null ? "Impossible de joindre api.zimb.app pour l'instant." : null;
      debugPrint('$e');
    }
    notifyListeners();
    final idx = index;
    if (idx == null) return;
    await Future.wait([for (final c in idx.categories) _synchroniser(c), _logoTmdb(idx)]);
    await _purgerImages();
  }

  /// Efface du cache les images que plus aucun élément local ne référence
  /// (sorti des catalogues, histoire oubliée, favori retiré) ; les autres
  /// restent, pour ne rien retélécharger.
  Future<void> _purgerImages() async {
    final utiles = <String>{
      for (final l in _elements.values)
        for (final e in l) ...imagesDe(e.json),
      for (final f in _favoris) ...imagesDe(f.$2),
      for (final l in nouveautes.values)
        for (final n in l ?? const <Nouveaute>[]) ...imagesDe(n.element.json),
    };
    try {
      final n = await purgerImages(utiles);
      if (n > 0) debugPrint('Images retirées du cache : $n');
    } catch (e) {
      debugPrint('Purge des images : $e');
    }
  }

  Future<void> _synchroniser(Categorie c) async {
    etats[c.id] = etat(c.id).avec(enCours: true, effacerErreur: true);
    notifyListeners();
    try {
      final r = await synchro.categorie(c);
      debugPrint('$r');
      await _rechargerProjet(c.id);
      etats[c.id] = etat(c.id).avec(enCours: false, effacerErreur: true);
    } catch (e) {
      debugPrint('Synchro ${c.id} : $e');
      etats[c.id] = etat(c.id).avec(enCours: false, erreur: 'Hors ligne : données du ${_dateLocale(c.id)}');
    }
    notifyListeners();
    await Future.wait([
      _nouveautes(c),
      if (c.seances != null) _seances(c),
      if (c.departs != null) _departs(c),
      if (c.aLaUne != null) _aLaUne(c),
      if (c.sujetsSemaine != null) _sujets(c),
    ]);
    notifyListeners();
  }

  String _dateLocale(String projet) {
    final le = etat(projet).local.synchroLe;
    if (le == null) return 'jamais synchronisées';
    return '${le.toLocal().day}/${le.toLocal().month}';
  }

  Future<void> _nouveautes(Categorie c) async {
    if (c.synchronisation.parCurseur) {
      // news : les histoires apparues cette semaine, les plus suivies d'abord.
      nouveautes[c.id] = _nouveautesHistoires(c.id);
      return;
    }
    final adresse = c.nouveautes;
    if (adresse == null) return;
    try {
      final brut = await api.lire(adresse);
      final texte = jsonEncode(brut);
      await magasin.ecrireCache('nouveautes:${c.id}', texte);
      nouveautes[c.id] = _lireNouveautes(texte);
    } on ErreurApi catch (e) {
      debugPrint('$e');
      nouveautes.putIfAbsent(c.id, () => null);
    }
  }

  List<Nouveaute> _lireNouveautes(String texte) {
    final j = jsonDecode(texte);
    final debut = visites.debutSemaine;
    if (j is! Map || j['elements'] is! List) return const [];
    return (j['elements'] as List)
        .whereType<Map>()
        .map((x) => Nouveaute.fromJson(x.cast<String, dynamic>()))
        .whereType<Nouveaute>()
        .where((n) => n.ajouteLe.isAfter(debut))
        .toList();
  }

  List<Nouveaute> _nouveautesHistoires(String projet) {
    final debut = visites.debutSemaine;
    final liste = <(int, Nouveaute)>[];
    for (final e in elements(projet)) {
      final premiere = DateTime.tryParse('${e.details['premiere_vue'] ?? ''}') ?? DateTime.tryParse(e.date ?? '');
      if (premiere == null || !premiere.isAfter(debut)) continue;
      final n = e.details['nb_sources'];
      liste.add((n is int ? n : 0, Nouveaute(ajouteLe: premiere, element: e)));
    }
    liste.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final x in liste) x.$2];
  }

  Future<void> _seances(Categorie c) async {
    try {
      final brut = await api.lire(c.seances!);
      final texte = jsonEncode(brut);
      await magasin.ecrireCache('seances:${c.id}', texte);
      seances = _lireSeances(texte);
    } on ErreurApi catch (e) {
      debugPrint('$e');
    }
  }

  SeancesCine? _lireSeances(String texte) {
    try {
      return SeancesCine.fromJson((jsonDecode(texte) as Map).cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  Future<void> _aLaUne(Categorie c) async {
    try {
      final texte = jsonEncode(await api.lire(c.aLaUne!));
      await magasin.ecrireCache('a_la_une:${c.id}', texte);
      aLaUne[c.id] = lireALaUne(texte);
    } on ErreurApi catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> _sujets(Categorie c) async {
    try {
      final texte = await api.texte(c.sujetsSemaine!);
      await magasin.ecrireCache('sujets:${c.id}', texte);
      sujets[c.id] = lireSujets(texte);
    } on ErreurApi catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> _departs(Categorie c) async {
    try {
      final brut = await api.lire(c.departs!);
      final texte = jsonEncode(brut);
      await magasin.ecrireCache('departs:${c.id}', texte);
      departs = _lireDeparts(texte);
    } on ErreurApi catch (e) {
      debugPrint('$e');
    }
  }

  List<Depart> _lireDeparts(String texte) {
    final j = jsonDecode(texte);
    if (j is! Map || j['departs'] is! List) return const [];
    return (j['departs'] as List)
        .whereType<Map>()
        .map((d) => Depart.fromJson(d.cast<String, dynamic>()))
        .whereType<Depart>()
        .toList();
  }

  Future<void> _logoTmdb(ZimbIndex idx) async {
    final logo = idx.categorie('tv')?.attribution?.logo;
    if (logo == null || !logo.endsWith('.svg') || logoTmdb != null) return;
    try {
      logoTmdb = await api.texte(logo);
      await magasin.ecrireCache('logo:tv', logoTmdb!);
      notifyListeners();
    } on ErreurApi catch (e) {
      debugPrint('$e');
    }
  }

  /// Élément complet : en local, sinon son endpoint JSON (`api`), sinon la
  /// copie gardée dans les favoris, sinon la version courte reçue.
  Future<ZimbElement> elementComplet(ZimbElement court) async {
    final local = _parId[court.id];
    if (local != null && local.complet) return local;
    final c = index?.categorieDe(court.id);
    final adresse = adresseElement(court, c);
    if (adresse != null) {
      try {
        final j = await api.lire(adresse);
        final e = j['element'];
        if (e is Map) return ZimbElement(e.cast<String, dynamic>());
      } on ErreurApi catch (e) {
        debugPrint('$e');
      }
    }
    for (final f in _favoris) {
      if (f.$1 == court.id) return ZimbElement(f.$2);
    }
    return local ?? court;
  }

  // Favoris (sur le téléphone, sans compte).

  bool estFavori(String id) => _favoris.any((f) => f.$1 == id);

  /// Favoris : la version locale à jour si elle existe, sinon la copie gardée.
  List<ZimbElement> get favoris => [for (final f in _favoris) _parId[f.$1] ?? ZimbElement(f.$2)];

  Future<void> basculerFavori(ZimbElement e) async {
    if (estFavori(e.id)) {
      await magasin.retirerFavori(e.id);
    } else {
      await magasin.ajouterFavori(e.id, e.json);
    }
    _favoris = await magasin.favoris();
    notifyListeners();
  }

  /// Nombre d'éléments par catégorie (tuiles de l'accueil).
  int total(String projet) => elements(projet).length;

  DateTime maintenant() => _maintenant();
}

/// `api_v1_a_la_une` : les histoires du classement, dans l'ordre des rangs.
List<ZimbElement> lireALaUne(String texte) {
  try {
    final j = jsonDecode(texte);
    if (j is! Map || j['elements'] is! List) return const [];
    return (j['elements'] as List).whereType<Map>().map((m) => ZimbElement(m.cast<String, dynamic>())).toList();
  } catch (_) {
    return const [];
  }
}

/// `week_topics` : liste de sujets.
List<SujetSemaine> lireSujets(String texte) {
  try {
    final j = jsonDecode(texte);
    if (j is! List) return const [];
    return j
        .whereType<Map>()
        .map((m) => SujetSemaine.fromJson(m.cast<String, dynamic>()))
        .whereType<SujetSemaine>()
        .toList();
  } catch (_) {
    return const [];
  }
}
