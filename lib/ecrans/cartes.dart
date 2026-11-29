// Cartes d'éléments construites avec la déclinaison de leur catégorie.

import 'package:flutter/material.dart';

import '../app.dart';
import '../declinaisons/declinaison.dart';
import '../donnees/depot.dart';
import '../donnees/modeles.dart';
import '../theme/jetons.dart';
import '../widgets/carte_element.dart';
import '../widgets/communs.dart';
import '../widgets/vignette.dart';

ContexteZimb contexteDe(Depot depot, String? projet) => ContexteZimb(
  index: depot.index!,
  categorie: depot.index!.categorie(projet ?? ''),
  seances: depot.seances,
  maintenant: depot.maintenant(),
);

/// Carte de catalogue : tous les emplacements de la déclinaison.
Widget carteCatalogue(
  BuildContext context,
  ZimbElement e,
  ContexteZimb ctx, {
  String? option,
  Map<String, String> facettes = const {},
}) {
  final d = declinaisonDe(e.projet);
  return CarteElement(
    vignette: Vignette(element: e, categorie: ctx.categorie, forme: d.forme(e), contenuSans: d.contenuSans(e, ctx)),
    surtitre: d.surtitreCarte(e, ctx),
    titre: e.titre,
    encre: ctx.encre,
    sousTitre: d.sousTitreCarte(e, ctx),
    ligne: d.ligneCarte(context, e, ctx, option: option, facettes: facettes),
    badges: d.badgesCarte(e, ctx),
    onTap: () => ouvrirFiche(context, e),
  );
}

/// Carte courte (accueil, recherche, favoris) : n'utilise que les champs
/// communs, présents aussi dans les versions courtes (nouveautés, recherche).
Widget carteCourte(
  BuildContext context,
  ZimbElement e,
  ContexteZimb ctx, {
  String? surtitre,
  String? sousTitre,
  bool attenuee = false,
  int etiquettes = 1,
}) {
  final d = declinaisonDe(e.projet);
  final sur = surtitre ?? [ctx.nomType(e.type), if (e.etiquettes.isNotEmpty) e.etiquettes.first].join(' · ');
  final sous = sousTitre ?? e.sousTitre;
  // En puces, les étiquettes qui ne sont ni dans le surtitre ni dans le sous-titre.
  final deja = '${sur.toLowerCase()} ${(sous ?? '').toLowerCase()}';
  final puces = e.etiquettes.where((t) => t != "Aujourd'hui" && !deja.contains(t.toLowerCase()));
  return CarteElement(
    vignette: Vignette(element: e, categorie: ctx.categorie, forme: d.forme(e), contenuSans: d.contenuSans(e, ctx)),
    surtitre: sur,
    titre: e.titre,
    encre: ctx.encre,
    sousTitre: sous,
    badges: [
      if (d.badgeNc && e.dispoNc != null) BadgeNc(e.dispoNc),
      if (e.note != null) Note(e.note!),
      for (final t in puces.take(etiquettes))
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: Z.piste, borderRadius: BorderRadius.circular(999)),
          child: Text(t, style: Textes.petit),
        ),
    ],
    attenuee: attenuee,
    onTap: () => ouvrirFiche(context, e),
  );
}
