// Section en accordéon de la fiche (Résumé, Infos, et la section propre à
// chaque catégorie).

import 'package:flutter/material.dart';

import '../theme/jetons.dart';

class SectionFiche extends StatefulWidget {
  const SectionFiche({
    super.key,
    required this.titre,
    required this.enfant,
    this.droite,
    this.ouverte = true,
    this.resumeFerme,
  });

  final String titre;
  final Widget enfant;

  /// Petit texte à droite du titre (« relevées à 13 h 47 »).
  final String? droite;
  final bool ouverte;

  /// Texte affiché à droite quand la section est fermée (Infos).
  final String? resumeFerme;

  @override
  State<SectionFiche> createState() => _SectionFicheState();
}

class _SectionFicheState extends State<SectionFiche> {
  late bool _ouverte = widget.ouverte;

  @override
  Widget build(BuildContext context) {
    final droite = _ouverte ? widget.droite : (widget.resumeFerme ?? widget.droite);
    return Container(
      decoration: decorationCarte(ombre: false),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(Rayons.carte),
              onTap: () => setState(() => _ouverte = !_ouverte),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Row(
                  children: [
                    Text(widget.titre, style: Textes.titreSection),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        droite ?? '',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Textes.inter(12.5, FontWeight.w400, couleur: Z.encreDouce),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _ouverte ? 0.5 : 0,
                      duration: Durees.accordeon,
                      curve: courbeDouce,
                      child: Icon(Icons.keyboard_arrow_down_rounded, color: Z.encreDouce),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: Durees.accordeon,
              curve: courbeDouce,
              alignment: Alignment.topCenter,
              child: _ouverte
                  ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: widget.enfant)
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lignes « libellé : valeur » de la section Infos.
class LignesInfos extends StatelessWidget {
  const LignesInfos(this.lignes, {super.key});
  final List<(String, String)> lignes;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, l) in lignes.indexed) ...[
        if (i > 0) Divider(height: 14, color: Z.trait8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 128, child: Text(l.$1, style: Textes.meta)),
            Expanded(child: Text(l.$2, style: Textes.inter(13.5, FontWeight.w500))),
          ],
        ),
      ],
    ],
  );
}
