// Catalogue : un seul gabarit (en-tête teinté de la couleur de la catégorie,
// recherche, sélecteur propre, puces des facettes, tri, liste de cartes),
// décliné par catégorie. Facettes et tris viennent de l'index commun.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../declinaisons/declinaison.dart';
import '../declinaisons/fil_actus.dart';
import '../donnees/depot.dart';
import '../donnees/modeles.dart';
import '../theme/jetons.dart';
import '../widgets/carte_affiche.dart';
import '../widgets/communs.dart';
import '../widgets/mention.dart';
import 'cartes.dart';
import 'filtres.dart';

class CatalogueEcran extends StatefulWidget {
  const CatalogueEcran({super.key, required this.categorieId});
  final String categorieId;

  @override
  State<CatalogueEcran> createState() => _CatalogueEcranState();
}

class _CatalogueEcranState extends State<CatalogueEcran> {
  final _texte = TextEditingController();
  EtatFiltres _f = const EtatFiltres();
  bool _optionChoisie = false;

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final depot = context.watch<Depot>();
    final index = depot.index;
    final c = index?.categorie(widget.categorieId);
    if (index == null || c == null) {
      return Scaffold(
        appBar: AppBar(backgroundColor: Z.sable),
        body: const MessageEtat('Catégorie introuvable.'),
      );
    }
    final d = declinaisonDe(c.id);
    final ctx = contexteDe(depot, c.id);
    final tous = depot.elements(c.id);
    final options = d.optionsSelecteur(ctx, tous);
    var option = _f.option;
    if (!_optionChoisie || (option != null && !options.any((o) => o.id == option))) {
      option = d.optionParDefaut(options);
    }
    final f = _f.copie(option: option);
    final dansOption = option == null ? tous : tous.where((e) => d.dansOption(e, option!, ctx)).toList();
    final tri = triDe(c, f.tri);
    final visibles = trier(
      filtrer(tous, c, d, ctx, f, estFavori: depot.estFavori),
      tri,
      valeur: tri == null ? null : (e) => d.valeurTri(e, tri, ctx, option),
    );
    // Les puces bascules (« En NC ») d'abord, comme sur les maquettes.
    final autres = c.facettes.where((x) => !d.facettesCachees.contains(x.id));
    final facettes = [...autres.where(facetteBooleenne), ...autres.where((x) => !facetteBooleenne(x))];
    final etat = depot.etat(c.id);
    // Actus triées par date : le fil du site (« En ce moment », puis par jour), avec les mêmes filtres.
    final enFil = d.fil && (tri == null || tri.id == 'date');
    final aLaUne = enFil
        ? filtrer(depot.aLaUne[c.id] ?? const [], c, d, ctx, f, estFavori: depot.estFavori)
        : const <ZimbElement>[];

    return Scaffold(
      body: RefreshIndicator(
        color: c.encre,
        onRefresh: depot.rafraichir,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Stack(
                children: [
                  FondCategorie(categorie: c, hauteur: 300 + MediaQuery.paddingOf(context).top),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _BarreHaut(
                            titre: c.nom,
                            favorisSeuls: f.favorisSeuls,
                            onFavoris: () => setState(() => _f = _f.copie(favorisSeuls: !_f.favorisSeuls)),
                          ),
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Surtitre(d.surtitreEntete(ctx), couleur: c.encre),
                                const SizedBox(height: 4),
                                Text(_titre(c), style: Textes.titreEcran),
                                const SizedBox(height: 4),
                                Text(d.metaEntete(ctx, tous.length, etat.local), style: Textes.meta),
                                if (etat.erreur != null) ...[
                                  const SizedBox(height: 4),
                                  Text(etat.erreur!, style: Textes.petit.copyWith(color: Z.base.dispoNon.$1)),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          ChampRecherche(
                            controleur: _texte,
                            indication: 'Rechercher dans ${c.nom}',
                            onChange: (t) => setState(() => _f = _f.copie(texte: t)),
                          ),
                          if (options.length > 1) ...[
                            const SizedBox(height: 14),
                            PisteSegments(
                              options: [for (final o in options) (o.id, o.libelle)],
                              choisi: option,
                              encre: c.encre,
                              defilable: options.length > 3 || options.any((o) => o.libelle.length > 12),
                              onChoix: (id) => setState(() {
                                _optionChoisie = true;
                                _f = _f.copie(option: id);
                              }),
                            ),
                          ],
                          if (facettes.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 36,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  for (final x in facettes)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: _puce(context, x, dansOption),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              children: [
                                Expanded(child: Text(d.resume(ctx, visibles, option), style: Textes.meta)),
                                if (c.tris.length > 1)
                                  TextButton(
                                    onPressed: () => _choisirTri(context, c, f),
                                    style: TextButton.styleFrom(
                                      foregroundColor: Z.encre,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    child: Text(
                                      'Trier : ${triDe(c, f.tri)?.nom ?? ''} ▾',
                                      style: Textes.inter(13, FontWeight.w600),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (tous.isEmpty)
              SliverToBoxAdapter(
                child: MessageEtat(
                  etat.enCours ? 'Synchronisation du catalogue…' : (etat.erreur ?? 'Catalogue vide pour l’instant.'),
                  icone: etat.enCours ? Icons.downloading_rounded : Icons.cloud_off_rounded,
                ),
              )
            else if (visibles.isEmpty)
              SliverToBoxAdapter(
                child: MessageEtat(
                  'Aucun résultat.',
                  icone: Icons.filter_alt_off_outlined,
                  action: f.actifs
                      ? OutlinedButton(
                          onPressed: () => setState(() {
                            _texte.clear();
                            _f = EtatFiltres(option: _f.option, tri: _f.tri);
                          }),
                          child: const Text('Effacer les filtres'),
                        )
                      : null,
                ),
              )
            else if (enFil)
              ...filActus(
                context,
                ctx: ctx,
                aLaUne: aLaUne,
                visibles: visibles,
                sujets: f.texte.isEmpty ? depot.sujets[c.id] ?? const [] : const [],
                sujetActif: f.facettes['sujet'],
                heures: 3,
                onSujet: (tag) => setState(() {
                  final m = Map.of(_f.facettes);
                  tag == null ? m.remove('sujet') : m['sujet'] = tag;
                  _f = _f.copie(facettes: m);
                }),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: Builder(
                  builder: (context) {
                    // Une colonne de grandes cartes portrait ; deux colonnes de
                    // cartes carrées pour les jeux.
                    final colonnes = d.colonnes(MediaQuery.sizeOf(context).width);
                    final lignes = enLignes(visibles, colonnes);
                    return SliverList.separated(
                      itemCount: lignes.length,
                      separatorBuilder: (_, _) => SizedBox(height: colonnes > 1 ? 12 : 18),
                      itemBuilder: (context, i) => colonnes == 1
                          ? carteAffiche(context, lignes[i].first, ctx, option: option, facettes: f.facettes)
                          : LigneCartes(
                              colonnes: colonnes,
                              cartes: [
                                for (final e in lignes[i])
                                  carteAffiche(context, e, ctx, option: option, facettes: f.facettes, compacte: true),
                              ],
                            ),
                    );
                  },
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              sliver: SliverToBoxAdapter(
                child: MentionSource(categorie: c, logoSvg: c.id == 'tv' ? depot.logoTmdb : null, centree: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Titre de l'en-tête : l'accroche de l'index, jusqu'à la première virgule.
  String _titre(Categorie c) {
    final a = c.accroche.split(',').first.trim();
    return a.isEmpty ? c.nom : a;
  }

  Widget _puce(BuildContext context, Facette x, List<ZimbElement> elements) {
    final valeur = _f.facettes[x.id];
    if (facetteBooleenne(x)) {
      final actif = valeur == 'true';
      return PuceFiltre(
        libelle: x.nom,
        actif: actif,
        chevron: false,
        onTap: () => setState(() {
          final m = Map.of(_f.facettes);
          actif ? m.remove(x.id) : m[x.id] = 'true';
          _f = _f.copie(facettes: m);
        }),
      );
    }
    return PuceFiltre(
      libelle: valeur == null ? x.nom : x.libelle(valeur),
      actif: valeur != null,
      onTap: () => _choisirValeur(context, x, elements),
    );
  }

  Future<void> _choisirValeur(BuildContext context, Facette x, List<ZimbElement> elements) async {
    final valeurs = valeursFacette(elements, x);
    final actuelle = _f.facettes[x.id];
    final choix = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: valeurs.length > 8 ? 0.6 : 0.42,
        maxChildSize: 0.9,
        builder: (context, defile) => ListView(
          controller: defile,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(x.nom, style: Textes.inter(18, FontWeight.w800)),
            ),
            ListTile(
              title: Text('Tout', style: Textes.inter(15, actuelle == null ? FontWeight.w700 : FontWeight.w500)),
              trailing: actuelle == null ? Icon(Icons.check_rounded, color: Z.encre) : null,
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final (v, n) in valeurs)
              ListTile(
                title: Text(
                  majuscule(x.libelle(v)),
                  style: Textes.inter(15, v == actuelle ? FontWeight.w700 : FontWeight.w500),
                ),
                subtitle: Text('$n', style: Textes.petit),
                trailing: v == actuelle ? Icon(Icons.check_rounded, color: Z.encre) : null,
                onTap: () => Navigator.pop(context, v),
              ),
          ],
        ),
      ),
    );
    if (choix == null || !mounted) return;
    setState(() {
      final m = Map.of(_f.facettes);
      choix.isEmpty ? m.remove(x.id) : m[x.id] = choix;
      _f = _f.copie(facettes: m);
    });
  }

  Future<void> _choisirTri(BuildContext context, Categorie c, EtatFiltres f) async {
    final actuel = triDe(c, f.tri)?.id;
    final choix = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Trier', style: Textes.inter(18, FontWeight.w800)),
            ),
            for (final t in c.tris)
              ListTile(
                title: Text(t.nom, style: Textes.inter(15, t.id == actuel ? FontWeight.w700 : FontWeight.w500)),
                subtitle: Text(t.croissant ? 'Croissant' : 'Décroissant', style: Textes.petit),
                trailing: t.id == actuel ? Icon(Icons.check_rounded, color: c.encre) : null,
                onTap: () => Navigator.pop(context, t.id),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (choix != null && mounted) setState(() => _f = _f.copie(tri: choix));
  }
}

class _BarreHaut extends StatelessWidget {
  const _BarreHaut({required this.titre, required this.favorisSeuls, required this.onFavoris});
  final String titre;
  final bool favorisSeuls;
  final VoidCallback onFavoris;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: Row(
      children: [
        BoutonVerre(
          icone: Icons.chevron_left_rounded,
          libelle: 'Retour',
          onTap: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        Expanded(
          child: Text(titre, textAlign: TextAlign.center, style: Textes.inter(18, FontWeight.w700)),
        ),
        BoutonVerre(
          icone: favorisSeuls ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          libelle: favorisSeuls ? 'Tout afficher' : 'Favoris de la catégorie',
          couleur: favorisSeuls ? const Color(0xFFB42318) : null,
          onTap: onFavoris,
        ),
      ],
    ),
  );
}
