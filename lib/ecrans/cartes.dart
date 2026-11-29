// Cartes d'éléments construites avec la déclinaison de leur catégorie.

import 'package:flutter/material.dart';

import '../app.dart';
import '../declinaisons/declinaison.dart';
import '../donnees/depot.dart';
import '../donnees/modeles.dart';
import '../theme/jetons.dart';
import '../widgets/carte_affiche.dart';
import '../widgets/carte_element.dart';
import '../widgets/communs.dart';
import '../widgets/vignette.dart';

ContexteZimb contexteDe(Depot depot, String? projet) => ContexteZimb(
  index: depot.index!,
  categorie: depot.index!.categorie(projet ?? ''),
  seances: depot.seances,
  maintenant: depot.maintenant(),
);

/// Grande carte portrait (catalogue, nouveautés de l'accueil) : l'image de la
/// déclinaison en pleine carte, le texte posé dessus, puis la ligne propre et
/// les badges. Une version courte (sans `details`) n'a que les champs communs.
Widget carteAffiche(
  BuildContext context,
  ZimbElement e,
  ContexteZimb ctx, {
  String? surtitre,
  String? sousTitre,
  String? option,
  Map<String, String> facettes = const {},
  bool compacte = false,
}) {
  final d = declinaisonDe(e.projet);
  final sur = surtitre ?? (e.complet ? d.surtitreCarte(e, ctx) : ctx.nomType(e.type));
  final sous = sousTitre ?? (e.complet ? d.sousTitreCarte(e, ctx) : e.sousTitre);
  // La disponibilité vérifiée et la note vont sur l'image ; « non vérifié »
  // reste discret, dessous.
  final verifie = d.badgeNc && e.dispoNc != null;
  final dessous = e.complet
      ? d.badgesCarte(e, ctx).where((w) => w is! Note && !(w is BadgeNc && w.dispo != null)).toList()
      : [
          for (final t in _etiquettesUtiles(e, '$sur ${sous ?? ''}').take(2))
            Pastille(t, fond: ctx.doux, encre: ctx.encre),
        ];
  return CarteAffiche(
    plan: d.affiche(e, ctx),
    surtitre: sur,
    titre: e.titre,
    sousTitre: sous,
    accent: ctx.categorie?.accent ?? Z.neutre,
    doux: ctx.doux,
    badgesHaut: [
      if (verifie) BadgeNc(e.dispoNc, grand: !compacte),
      if (e.note != null) Note(e.note!, encadree: true),
    ],
    texte: d.texteAffiche(e),
    ligne: e.complet ? d.ligneCarte(context, e, ctx, option: option, facettes: facettes) : null,
    badges: dessous,
    onTap: () => ouvrirFiche(context, e),
    compacte: compacte,
  );
}

/// Étiquettes qui ne répètent ni le surtitre ni le sous-titre.
Iterable<String> _etiquettesUtiles(ZimbElement e, String deja) {
  final d = deja.toLowerCase();
  return e.etiquettes.where((t) => t != "Aujourd'hui" && !d.contains(t.toLowerCase()));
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
