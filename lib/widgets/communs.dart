// Briques communes des maquettes : surtitre à trait court, badges, puces,
// piste en creux, boutons en verre, champ de recherche.

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../donnees/modeles.dart';
import '../outils/dates.dart';
import '../theme/jetons.dart';

/// Surtitre à trait court : « — STREAMING · SÉRIE ».
class Surtitre extends StatelessWidget {
  const Surtitre(this.texte, {super.key, required this.couleur});
  final String texte;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 16,
        height: 2,
        decoration: BoxDecoration(color: couleur, borderRadius: BorderRadius.circular(2)),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(texte.toUpperCase(), style: Textes.surtitre(couleur), maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ],
  );
}

/// Pastille arrondie (badges, étiquettes).
class Pastille extends StatelessWidget {
  const Pastille(this.texte, {super.key, this.fond, this.encre, this.bord, this.icone, this.grande = false});

  final String texte;
  final Color? fond;
  final Color? encre;
  final Color? bord;
  final IconData? icone;
  final bool grande;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: grande ? 10 : 8, vertical: grande ? 4 : 3),
    decoration: BoxDecoration(
      color: fond ?? Z.piste,
      borderRadius: BorderRadius.circular(999),
      border: bord == null ? null : Border.all(color: bord!),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icone != null) ...[Icon(icone, size: 13, color: encre ?? Z.encreDouce), const SizedBox(width: 4)],
        Flexible(
          child: Text(
            texte,
            style: Textes.puce.copyWith(color: encre ?? Z.encreDouce),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}

/// Badge de disponibilité en Nouvelle-Calédonie.
class BadgeNc extends StatelessWidget {
  const BadgeNc(this.dispo, {super.key, this.grand = false});
  final bool? dispo;
  final bool grand;

  @override
  Widget build(BuildContext context) {
    final (texte, (encre, fond)) = switch (dispo) {
      true => ('Dispo NC', Z.base.dispoOui),
      false => ('Absent en NC', Z.base.dispoNon),
      null => ('Non vérifié', Z.base.dispoInconnu),
    };
    return Pastille(texte, fond: fond, encre: encre, grande: grand);
  }
}

/// « ★ 9,0 ».
class Note extends StatelessWidget {
  const Note(this.note, {super.key, this.encadree = false});
  final double note;
  final bool encadree;

  @override
  Widget build(BuildContext context) {
    final t = Text('★ ${nombre(note, decimales: 1)}', style: Textes.puce);
    if (!encadree) return t;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Z.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Z.trait10),
      ),
      child: t,
    );
  }
}

/// Bouton rond en verre, posé sur une photo ou un dégradé.
class BoutonVerre extends StatelessWidget {
  const BoutonVerre({super.key, required this.icone, required this.libelle, this.onTap, this.couleur});
  final IconData icone;
  final String libelle;
  final VoidCallback? onTap;
  final Color? couleur;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: libelle,
    child: Tooltip(
      message: libelle,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: Colors.white.withValues(alpha: 0.72),
            shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.7))),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(width: 44, height: 44, child: Icon(icone, size: 21, color: couleur ?? Z.encre)),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Piste en creux : tris, onglets et sélecteurs propres aux catégories.
class PisteSegments extends StatelessWidget {
  const PisteSegments({
    super.key,
    required this.options,
    required this.choisi,
    required this.onChoix,
    this.encre,
    this.defilable = false,
  });

  final List<(String, String)> options;
  final String? choisi;
  final ValueChanged<String> onChoix;
  final Color? encre;
  final bool defilable;

  @override
  Widget build(BuildContext context) {
    Widget segment((String, String) o) {
      final actif = o.$1 == choisi;
      return Semantics(
        selected: actif,
        button: true,
        child: GestureDetector(
          onTap: () => onChoix(o.$1),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: Durees.rapide,
            curve: courbeDouce,
            constraints: const BoxConstraints(minHeight: 36),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: actif ? Z.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: actif ? Ombres.segment : null,
            ),
            child: Text(
              o.$2,
              maxLines: 1,
              style: Textes.inter(
                13,
                actif ? FontWeight.w700 : FontWeight.w500,
                couleur: actif ? (encre ?? Z.encre) : Z.encreDouce,
              ),
            ),
          ),
        ),
      );
    }

    final contenu = defilable
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [for (final o in options) Padding(padding: const EdgeInsets.only(right: 4), child: segment(o))],
            ),
          )
        : Row(
            children: [
              for (final o in options)
                Expanded(
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: segment(o)),
                ),
            ],
          );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Z.piste, borderRadius: BorderRadius.circular(Rayons.piste)),
      child: contenu,
    );
  }
}

/// Puce de filtre (facette) : blanche, ou pleine encre quand elle est active.
class PuceFiltre extends StatelessWidget {
  const PuceFiltre({super.key, required this.libelle, required this.actif, required this.onTap, this.chevron = true});
  final String libelle;
  final bool actif;
  final VoidCallback onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) => Material(
    color: actif ? Z.encre : Z.surface,
    shape: StadiumBorder(side: actif ? BorderSide.none : BorderSide(color: Z.trait12)),
    child: InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(libelle, style: Textes.inter(13, FontWeight.w600, couleur: actif ? Colors.white : Z.encre)),
            if (chevron) ...[
              const SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: actif ? Colors.white : Z.encre),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Champ de recherche arrondi (rayon 16).
class ChampRecherche extends StatelessWidget {
  const ChampRecherche({
    super.key,
    required this.controleur,
    required this.indication,
    this.onChange,
    this.autofocus = false,
    this.fort = false,
    this.focus,
  });

  final TextEditingController controleur;
  final String indication;
  final ValueChanged<String>? onChange;
  final bool autofocus;

  /// Bord épais encre (écran de recherche).
  final bool fort;
  final FocusNode? focus;

  @override
  Widget build(BuildContext context) => Container(
    height: fort ? 50 : 48,
    padding: const EdgeInsets.only(left: 14, right: 8),
    decoration: BoxDecoration(
      color: Z.surface,
      borderRadius: BorderRadius.circular(Rayons.champ),
      border: Border.all(color: fort ? Z.encre : Z.trait10, width: fort ? 2 : 1),
      boxShadow: fort ? null : Ombres.champ,
    ),
    child: Row(
      children: [
        Icon(Icons.search_rounded, size: 21, color: Z.encre),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controleur,
            focusNode: focus,
            autofocus: autofocus,
            onChanged: onChange,
            textInputAction: TextInputAction.search,
            style: Textes.inter(fort ? 16 : 15, fort ? FontWeight.w500 : FontWeight.w400),
            decoration: InputDecoration(
              hintText: indication,
              hintStyle: Textes.inter(15, FontWeight.w400, couleur: Z.encreDouce),
              border: InputBorder.none,
              isCollapsed: true,
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: controleur,
          builder: (context, v, _) => v.text.isEmpty
              ? const SizedBox(width: 6)
              : IconButton(
                  tooltip: 'Effacer',
                  onPressed: () {
                    controleur.clear();
                    onChange?.call('');
                  },
                  icon: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: Z.piste, shape: BoxShape.circle),
                    child: Icon(Icons.close_rounded, size: 16, color: Z.encreDouce),
                  ),
                ),
        ),
      ],
    ),
  );
}

/// Titre de section de l'accueil : trait court + libellé, lien à droite.
class TitreSection extends StatelessWidget {
  const TitreSection(this.texte, {super.key, this.couleur, this.droite});
  final String texte;
  final Color? couleur;
  final Widget? droite;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Surtitre(texte, couleur: couleur ?? Z.encre)),
      ?droite,
    ],
  );
}

/// Fond teinté d'une catégorie : halo de l'accent en haut à droite, puis
/// fondu du doux vers le sable.
class FondCategorie extends StatelessWidget {
  const FondCategorie({super.key, required this.categorie, this.hauteur = 260});
  final Categorie? categorie;
  final double hauteur;

  @override
  Widget build(BuildContext context) {
    final accent = categorie?.accent ?? Z.neutre;
    final doux = categorie?.doux ?? Z.neutreDoux;
    return SizedBox(
      height: hauteur,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [doux, Z.sable],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.7, -1),
                radius: 1.1,
                colors: [accent.withValues(alpha: 0.33), accent.withValues(alpha: 0)],
                stops: const [0, 0.6],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Message d'état (vide, hors ligne, chargement).
class MessageEtat extends StatelessWidget {
  const MessageEtat(this.texte, {super.key, this.icone, this.action});
  final String texte;
  final IconData? icone;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
    child: Column(
      children: [
        if (icone != null) Icon(icone, size: 32, color: Z.encreDouce),
        if (icone != null) const SizedBox(height: 10),
        Text(texte, textAlign: TextAlign.center, style: Textes.meta),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}
