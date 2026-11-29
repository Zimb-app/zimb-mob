// Mention des sources (`attribution` de l'index). Pour tv, le logo et la
// phrase exigés par les conditions de l'API TMDB.

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../donnees/modeles.dart';
import '../outils/liens.dart';
import '../theme/jetons.dart';

class MentionSource extends StatelessWidget {
  const MentionSource({super.key, required this.categorie, this.logoSvg, this.centree = false});

  final Categorie categorie;

  /// Logo (SVG) gardé en local ; à défaut, chargé depuis son adresse.
  final String? logoSvg;
  final bool centree;

  @override
  Widget build(BuildContext context) {
    final a = categorie.attribution;
    if (a == null || a.texte.isEmpty) return const SizedBox.shrink();
    // Le logo vient du cache local (téléchargé à la synchronisation), sans
    // sa feuille <style> que flutter_svg ignore.
    final logo = logoSvg == null ? null : SvgPicture.string(svgSansStyle(logoSvg!), height: 16, semanticsLabel: 'TMDB');
    final contenu = Column(
      crossAxisAlignment: centree ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (logo != null) ...[logo, const SizedBox(height: 6)],
        Text(
          a.texte,
          textAlign: centree ? TextAlign.center : TextAlign.start,
          style: Textes.inter(11.5, FontWeight.w400, couleur: Z.encreDouce, interligne: 1.4),
        ),
      ],
    );
    if (a.lien == null) return contenu;
    return InkWell(
      onTap: () => ouvrirLien(context, a.lien),
      borderRadius: BorderRadius.circular(8),
      child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: contenu),
    );
  }
}

/// Remplace les règles de classe d'une feuille `<style>` (`.cls-1{fill:url(#a);}`)
/// par des attributs sur les éléments concernés : flutter_svg ne lit pas les
/// feuilles de style, et le logo TMDB en dépend pour son dégradé.
String svgSansStyle(String svg) {
  final regles = <String, String>{};
  for (final style in RegExp(r'<style[^>]*>([\s\S]*?)</style>').allMatches(svg)) {
    for (final r in RegExp(r'\.([\w-]+)\s*\{([^}]*)\}').allMatches(style.group(1)!)) {
      final attributs = r
          .group(2)!
          .split(';')
          .map((d) => d.split(':'))
          .where((d) => d.length == 2)
          .map((d) => '${d[0].trim()}="${d[1].trim()}"')
          .join(' ');
      regles[r.group(1)!] = attributs;
    }
  }
  var sortie = svg.replaceAll(RegExp(r'<style[^>]*>[\s\S]*?</style>'), '');
  regles.forEach((classe, attributs) => sortie = sortie.replaceAll('class="$classe"', attributs));
  return sortie;
}
