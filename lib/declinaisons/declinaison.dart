// Un catalogue et une fiche communs, déclinés par catégorie (planche
// « Structure ») : chaque catégorie ne remplit que ses emplacements propres
// (sélecteur et ligne de carte du catalogue, section propre de la fiche).
// Une catégorie inconnue de l'appli (ajoutée à l'index plus tard) utilise
// la déclinaison générique.

import 'package:flutter/material.dart';

import '../donnees/champs.dart';
import '../donnees/cine.dart';
import '../donnees/magasin.dart';
import '../donnees/modeles.dart';
import '../outils/dates.dart';
import '../theme/jetons.dart';
import '../widgets/carte_affiche.dart';
import '../widgets/communs.dart';
import '../widgets/images.dart';
import '../widgets/vignette.dart';
import 'cine.dart';
import 'news.dart';
import 'play.dart';
import 'tv.dart';

/// Option « tout » du sélecteur.
const String toutes = '*';

class OptionSelecteur {
  const OptionSelecteur(this.id, this.libelle);
  final String id;
  final String libelle;
}

/// Ce qu'une déclinaison peut lire pour s'afficher.
class ContexteZimb {
  const ContexteZimb({required this.index, required this.categorie, required this.maintenant, this.seances});

  final ZimbIndex index;
  final Categorie? categorie;
  final DateTime maintenant;
  final SeancesCine? seances;

  Color get encre => categorie?.encre ?? Z.neutre;
  Color get doux => categorie?.doux ?? Z.neutreDoux;
  String get nom => categorie?.nom ?? '';
  String nomType(String type) => index.nomType(type);
}

Declinaison declinaisonDe(String? projet) => switch (projet) {
  'tv' => const DeclinaisonTv(),
  'play' => const DeclinaisonJeux(),
  'cine' => const DeclinaisonCine(),
  'news' => const DeclinaisonActus(),
  _ => const DeclinaisonGenerique(),
};

class DeclinaisonGenerique extends Declinaison {
  const DeclinaisonGenerique();
}

abstract class Declinaison {
  const Declinaison();

  // ——— Catalogue ———

  /// Facette promue au sélecteur propre (retirée des puces).
  String? get facetteSelecteur => null;

  /// Catalogue en fil, comme news.zimb.app (« En ce moment », puis par jour), quand le tri est la date.
  bool get fil => false;

  /// Facettes de l'index qui ne deviennent pas des puces (celle du sélecteur).
  Set<String> get facettesCachees => {?facetteSelecteur};

  /// Valeur d'un élément pour un tri de l'index (le champ pointé du tri).
  Object? valeurTri(ZimbElement e, Tri tri, ContexteZimb ctx, String? option) => valeurChamp(e.json, tri.champ);

  /// Options du sélecteur propre ; vide : pas de sélecteur.
  List<OptionSelecteur> optionsSelecteur(ContexteZimb ctx, List<ZimbElement> elements) {
    final f = ctx.categorie?.facette(facetteSelecteur ?? '');
    if (f == null) return const [];
    final comptes = <String, int>{};
    for (final e in elements) {
      for (final v in valeursChamp(e.json, f.champ).map((v) => '$v').toSet()) {
        comptes[v] = (comptes[v] ?? 0) + 1;
      }
    }
    // L'ordre de l'index d'abord (listes du streaming), puis les plus fréquentes.
    final connues = f.valeurs.keys.where(comptes.containsKey).toList();
    final autres = comptes.keys.where((v) => !f.valeurs.containsKey(v)).toList()
      ..sort((a, b) => comptes[b]!.compareTo(comptes[a]!));
    return [
      if (f.valeurs.isEmpty) const OptionSelecteur(toutes, 'Tout'),
      for (final v in [...connues, ...autres]) OptionSelecteur(v, _majuscule(f.libelle(v))),
    ];
  }

  String? optionParDefaut(List<OptionSelecteur> options) => options.isEmpty ? null : options.first.id;

  bool dansOption(ZimbElement e, String option, ContexteZimb ctx) {
    if (option == toutes) return true;
    final f = ctx.categorie?.facette(facetteSelecteur ?? '');
    if (f == null) return true;
    return valeursChamp(e.json, f.champ).map((v) => '$v').contains(option);
  }

  /// Surtitre de l'en-tête : les types de la catégorie (« Films · Séries »).
  String surtitreEntete(ContexteZimb ctx) {
    final types = ctx.categorie?.types ?? const [];
    if (types.isEmpty) return ctx.nom;
    return types.map((t) => ctx.index.types[t]?.pluriel ?? t).join(' · ');
  }

  /// « 418 éléments · mis à jour il y a 2 h ».
  String metaEntete(ContexteZimb ctx, int total, EtatLocal etat) {
    final maj = DateTime.tryParse(etat.maj ?? '') ?? etat.synchroLe;
    final n = '$total ${total > 1 ? 'éléments' : 'élément'}';
    return maj == null ? n : '$n · mis à jour ${fraicheur(maj, maintenant: ctx.maintenant)}';
  }

  String resume(ContexteZimb ctx, List<ZimbElement> visibles, String? option) =>
      '${visibles.length} ${visibles.length > 1 ? 'résultats' : 'résultat'}';

  // ——— Grande carte (catalogue, nouveautés de l'accueil) ———

  /// L'image de la grande carte portrait : une affiche pleine pour les films
  /// et séries, sinon l'image floutée en fond et nette au centre.
  PlanAffiche affiche(ZimbElement e, ContexteZimb ctx) {
    final image = e.image;
    if (image == null) return const PlanAffiche();
    final grande = imageGrande(image);
    return e.type == 'film' || e.type == 'serie'
        ? PlanAffiche(image: grande)
        : PlanAffiche(image: grande, plein: false, premierPlan: grande, icone: e.type == 'jeu');
  }

  /// Colonnes de grandes cartes pour une largeur d'écran : une sur un
  /// téléphone, deux sur une tablette.
  int colonnes(double largeur) => largeur < 700 ? 1 : 2;

  /// Texte d'accroche sous l'image (résumé d'une histoire).
  String? texteAffiche(ZimbElement e) => null;

  // ——— Carte ———

  FormeVignette forme(ZimbElement e) => switch (e.type) {
    'film' || 'serie' => FormeVignette.affiche,
    'histoire' => FormeVignette.sans,
    _ => FormeVignette.carree,
  };

  /// Contenu d'une vignette sans image.
  Widget? contenuSans(ZimbElement e, ContexteZimb ctx) => null;

  String surtitreCarte(ZimbElement e, ContexteZimb ctx) =>
      [ctx.nomType(e.type), if (e.etiquettes.isNotEmpty) e.etiquettes.first].join(' · ');

  String? sousTitreCarte(ZimbElement e, ContexteZimb ctx) => e.sousTitre;

  /// Emplacement « ligne propre » de la carte.
  Widget? ligneCarte(
    BuildContext context,
    ZimbElement e,
    ContexteZimb ctx, {
    String? option,
    Map<String, String> facettes = const {},
  }) => null;

  /// La catégorie vérifie la disponibilité en NC (badge sur les cartes).
  bool get badgeNc => false;

  List<Widget> badgesCarte(ZimbElement e, ContexteZimb ctx) => [
    if (badgeNc) BadgeNc(e.dispoNc),
    if (e.note != null) Note(e.note!),
  ];

  // ——— Fiche ———

  /// Photo de l'en-tête (fondue dans la page) ; `null` : dégradé de la catégorie.
  String? imageEntete(ZimbElement e) => e.image;

  /// Contenu de l'en-tête sans photo (actus : nombre de sources).
  Widget? enteteSansImage(ZimbElement e, ContexteZimb ctx) => null;

  /// Icône posée à côté du titre (jeux).
  bool get iconeDansTitre => false;

  String surtitreFiche(ZimbElement e, ContexteZimb ctx) => [ctx.nom, ctx.nomType(e.type)].join(' · ');

  String? sousTitreFiche(ZimbElement e, ContexteZimb ctx) => e.sousTitre;

  List<Widget> badgesFiche(ZimbElement e, ContexteZimb ctx) => [
    if (badgeNc) BadgeNc(e.dispoNc, grand: true),
    if (e.note != null) Note(e.note!, encadree: true),
    for (final t in e.etiquettes.take(2)) Pastille(t, fond: ctx.doux, encre: ctx.encre, grande: true),
  ];

  String libelleAction(ZimbElement e, ContexteZimb ctx) => e.action ?? 'Ouvrir';
  String? adresseAction(ZimbElement e, ContexteZimb ctx) => e.url;

  String? texteResume(ZimbElement e) => e.description;
  String? noteResume(ZimbElement e) => null;

  /// Sections propres, placées entre le Résumé et les Infos.
  List<Widget> sectionsPropres(BuildContext context, ZimbElement e, ContexteZimb ctx) => const [];

  List<(String, String)> infos(ZimbElement e, ContexteZimb ctx) => [
    if (e.date != null) ('Date', _dateLisible(e.date!)),
    if (e.etiquettes.isNotEmpty) ('Étiquettes', e.etiquettes.join(', ')),
  ];

  /// Résumé de la section Infos fermée.
  String? resumeInfos(ZimbElement e, ContexteZimb ctx) => null;

  /// Pied de fiche : « source · mis à jour … ».
  String piedFiche(ZimbElement e, ContexteZimb ctx, EtatLocal etat) {
    final maj = DateTime.tryParse(etat.maj ?? '') ?? etat.synchroLe;
    final site = ctx.categorie?.domaine ?? 'zimb.app';
    return maj == null ? site : '$site · mis à jour ${fraicheur(maj, maintenant: ctx.maintenant)}';
  }
}

String _majuscule(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
String majuscule(String s) => _majuscule(s);

String _dateLisible(String iso) {
  final d = lireDate(iso);
  return d == null ? iso : dateCourte(d, annee: true);
}

String dateLisible(String iso) => _dateLisible(iso);

/// Année d'une date ISO (« 2008 »).
String? annee(Object? iso) => iso is String && iso.length >= 4 ? iso.substring(0, 4) : null;
