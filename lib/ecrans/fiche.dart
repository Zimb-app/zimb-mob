// Fiche : un seul gabarit (photo fondue dans la page, boutons en verre,
// surtitre, titre, badges, bouton d'action, puis des sections en accordéon).
// Résumé et Infos sont communs ; chaque catégorie ajoute sa section propre au
// même endroit. La bande-annonce n'est qu'une image : YouTube ne s'ouvre
// qu'au toucher.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../declinaisons/declinaison.dart';
import '../donnees/champs.dart';
import '../donnees/depot.dart';
import '../donnees/modeles.dart';
import '../outils/liens.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import '../widgets/mention.dart';
import '../widgets/section_fiche.dart';
import '../widgets/vignette.dart';
import 'cartes.dart';

class FicheEcran extends StatefulWidget {
  const FicheEcran({super.key, required this.id, this.apercu});
  final String id;

  /// Version déjà connue (carte touchée), affichée en attendant la complète.
  final ZimbElement? apercu;

  @override
  State<FicheEcran> createState() => _FicheEcranState();
}

class _FicheEcranState extends State<FicheEcran> {
  ZimbElement? _complet;
  bool _chargement = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final depot = context.read<Depot>();
    final local = depot.element(widget.id);
    if (_complet == null && !_chargement && (local == null || !local.complet)) {
      final court = local ?? widget.apercu ?? ZimbElement({'id': widget.id});
      _chargement = true;
      depot.elementComplet(court).then((e) {
        if (mounted) setState(() => _complet = e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final depot = context.watch<Depot>();
    final e = (depot.element(widget.id)?.complet ?? false)
        ? depot.element(widget.id)!
        : (_complet ?? depot.element(widget.id) ?? widget.apercu);
    if (e == null || depot.index == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _Fiche(element: e, depot: depot, enChargement: !e.complet && _complet == null);
  }
}

class _Fiche extends StatefulWidget {
  const _Fiche({required this.element, required this.depot, required this.enChargement});
  final ZimbElement element;
  final Depot depot;
  final bool enChargement;

  static const double hauteurPhoto = 290;

  @override
  State<_Fiche> createState() => _FicheState();
}

class _FicheState extends State<_Fiche> {
  final _defile = ScrollController();

  /// La photo est passée sous la barre d'état : un voile sable apparaît
  /// derrière les boutons en verre.
  final _voile = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _defile.addListener(() => _voile.value = _defile.offset > _Fiche.hauteurPhoto - 120);
  }

  @override
  void dispose() {
    _defile.dispose();
    _voile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final element = widget.element, depot = widget.depot, enChargement = widget.enChargement;
    const hauteurPhoto = _Fiche.hauteurPhoto;
    final e = element;
    final ctx = contexteDe(depot, e.projet);
    final c = ctx.categorie;
    final d = declinaisonDe(e.projet);
    final image = d.imageEntete(e);
    final haut = MediaQuery.paddingOf(context).top;
    final favori = depot.estFavori(e.id);
    final action = d.adresseAction(e, ctx);
    final resume = d.texteResume(e);
    final videos = e.medias.where((m) => m.youtube).toList();
    final infos = d.infos(e, ctx);
    final fiche = adresseFiche(e, c);

    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _defile,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _EntetePhoto(
                  image: image,
                  hauteur: hauteurPhoto + haut,
                  categorie: c,
                  sansImage: d.enteteSansImage(e, ctx),
                ),
                Transform.translate(
                  offset: const Offset(0, -54),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Titres(element: e, ctx: ctx, declinaison: d),
                        const SizedBox(height: 14),
                        if (action != null) ...[
                          _BoutonAction(libelle: d.libelleAction(e, ctx), couleur: ctx.encre, adresse: action),
                          const SizedBox(height: 14),
                        ],
                        if (enChargement) ...[
                          LinearProgressIndicator(color: ctx.encre, backgroundColor: ctx.doux, minHeight: 2),
                          const SizedBox(height: 14),
                        ],
                        if (resume != null && resume.isNotEmpty) ...[
                          SectionFiche(titre: 'Résumé', droite: d.noteResume(e), enfant: _TexteDepliable(resume)),
                          const SizedBox(height: 12),
                        ],
                        for (final s in d.sectionsPropres(context, e, ctx)) ...[s, const SizedBox(height: 12)],
                        if (videos.isNotEmpty) ...[
                          SectionFiche(
                            titre: videos.length > 1 ? 'Vidéos' : 'Bande-annonce',
                            droite: "s'ouvre dans YouTube",
                            enfant: Column(
                              children: [
                                for (final (i, v) in videos.take(3).indexed) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  _Video(media: v),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (infos.isNotEmpty || fiche != null) ...[
                          SectionFiche(
                            titre: 'Infos',
                            ouverte: false,
                            resumeFerme: d.resumeInfos(e, ctx),
                            enfant: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (infos.isNotEmpty) LignesInfos(infos),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    if (fiche != null) _Lien('Fiche sur ${c?.domaine ?? 'zimb.app'}', fiche),
                                    if (e.details['lien_tmdb'] is String)
                                      _Lien('Voir sur TMDB', e.details['lien_tmdb'] as String),
                                    if (e.details['igdb'] is String)
                                      _Lien('Voir sur IGDB', e.details['igdb'] as String),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (c != null)
                          MentionSource(categorie: c, logoSvg: c.id == 'tv' ? depot.logoTmdb : null, centree: true),
                        const SizedBox(height: 6),
                        Text(
                          d.piedFiche(e, ctx, depot.etat(e.projet).local),
                          textAlign: TextAlign.center,
                          style: Textes.petit,
                        ),
                        SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: haut + 72,
            child: IgnorePointer(
              child: ValueListenableBuilder(
                valueListenable: _voile,
                builder: (context, visible, _) => AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: Durees.rapide,
                  curve: courbeDouce,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Z.sable, Z.sable.withValues(alpha: 0.92), Z.sable.withValues(alpha: 0)],
                        stops: const [0, 0.7, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: haut + 14,
            child: Row(
              children: [
                BoutonVerre(
                  icone: Icons.chevron_left_rounded,
                  libelle: 'Retour',
                  onTap: () => context.canPop() ? context.pop() : context.go('/'),
                ),
                const Spacer(),
                BoutonVerre(
                  icone: favori ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  libelle: favori ? 'Retirer des favoris' : 'Ajouter aux favoris',
                  couleur: favori ? const Color(0xFFB42318) : null,
                  onTap: () => depot.basculerFavori(e),
                ),
                const SizedBox(width: 8),
                BoutonVerre(
                  icone: Icons.ios_share_rounded,
                  libelle: 'Partager',
                  onTap: () => SharePlus.instance.share(
                    ShareParams(text: [e.titre, ?(fiche ?? e.url)].join('\n'), subject: e.titre),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntetePhoto extends StatelessWidget {
  const _EntetePhoto({required this.image, required this.hauteur, required this.categorie, this.sansImage});
  final String? image;
  final double hauteur;
  final Categorie? categorie;
  final Widget? sansImage;

  @override
  Widget build(BuildContext context) {
    final accent = categorie?.accent ?? Z.neutre;
    final doux = categorie?.doux ?? Z.neutreDoux;
    final degrade = DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.6, -0.8),
          radius: 1.1,
          colors: [accent.withValues(alpha: 0.4), accent.withValues(alpha: 0)],
          stops: const [0, 0.65],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [doux, Z.sable]),
        ),
      ),
    );
    return SizedBox(
      height: hauteur,
      child: Stack(
        fit: StackFit.expand,
        children: [
          degrade,
          if (image != null)
            CachedNetworkImage(
              imageUrl: image!,
              fit: BoxFit.cover,
              fadeInDuration: Durees.photo,
              fadeInCurve: courbeDouce,
              errorWidget: (_, _, _) => const SizedBox.shrink(),
            )
          else if (sansImage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: Center(child: sansImage),
            ),
          // Photo fondue dans la page : voile encre en haut, sable en bas.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Z.encre.withValues(alpha: image == null ? 0 : 0.35),
                  Z.encre.withValues(alpha: 0),
                  Z.sable.withValues(alpha: 0),
                  Z.sable,
                ],
                stops: const [0, 0.3, 0.55, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Titres extends StatelessWidget {
  const _Titres({required this.element, required this.ctx, required this.declinaison});
  final ZimbElement element;
  final ContexteZimb ctx;
  final Declinaison declinaison;

  @override
  Widget build(BuildContext context) {
    final e = element, d = declinaison;
    final sous = d.sousTitreFiche(e, ctx);
    final badges = d.badgesFiche(e, ctx);
    final titre = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Surtitre(d.surtitreFiche(e, ctx), couleur: ctx.encre),
        const SizedBox(height: 6),
        Text(e.titre, style: Textes.titreFiche),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (d.iconeDansTitre && e.image != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: Ombres.carte,
                ),
                child: Vignette(element: e, categorie: ctx.categorie, forme: d.forme(e), echelle: 1.15),
              ),
              const SizedBox(width: 14),
              Expanded(child: titre),
            ],
          )
        else
          titre,
        if (sous != null && sous.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(sous, style: Textes.inter(14, FontWeight.w400, couleur: Z.encreDouce)),
        ],
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: badges),
        ],
      ],
    );
  }
}

class _BoutonAction extends StatelessWidget {
  const _BoutonAction({required this.libelle, required this.couleur, required this.adresse});
  final String libelle;
  final Color couleur;
  final String adresse;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: () => ouvrirLien(context, adresse),
    style: FilledButton.styleFrom(
      backgroundColor: couleur,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: Textes.bouton,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: Text(libelle, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        const Icon(Icons.arrow_outward_rounded, size: 19),
      ],
    ),
  );
}

/// Trois lignes, puis « Lire la suite ».
class _TexteDepliable extends StatefulWidget {
  const _TexteDepliable(this.texte);
  final String texte;

  @override
  State<_TexteDepliable> createState() => _TexteDepliableState();
}

class _TexteDepliableState extends State<_TexteDepliable> {
  bool _tout = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final style = Textes.corps;
      final mesure = TextPainter(
        text: TextSpan(text: widget.texte, style: style),
        maxLines: 4,
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: contraintes.maxWidth);
      final long = mesure.didExceedMaxLines;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: Durees.accordeon,
            curve: courbeDouce,
            alignment: Alignment.topCenter,
            child: Text(
              widget.texte,
              style: style,
              maxLines: _tout ? null : 4,
              overflow: _tout ? TextOverflow.visible : TextOverflow.ellipsis,
            ),
          ),
          if (long)
            TextButton(
              onPressed: () => setState(() => _tout = !_tout),
              style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: Z.encre),
              child: Text(_tout ? 'Réduire' : 'Lire la suite', style: Textes.inter(13.5, FontWeight.w600)),
            ),
        ],
      );
    },
  );
}

/// Vignette fixe d'une vidéo YouTube. Rien ne se lance ici : le toucher
/// ouvre YouTube (appli ou navigateur).
class _Video extends StatelessWidget {
  const _Video({required this.media});
  final Media media;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ouvrir ${media.titre ?? 'la vidéo'} dans YouTube',
    child: InkWell(
      onTap: () => ouvrirLien(context, adresseYoutube(media.id)),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: vignetteYoutube(media.id),
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => Container(color: Z.piste),
                  ),
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (media.titre != null) ...[
            const SizedBox(height: 6),
            Text(media.titre!, style: Textes.meta, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ],
      ),
    ),
  );
}

class _Lien extends StatelessWidget {
  const _Lien(this.libelle, this.adresse);
  final String libelle;
  final String adresse;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => ouvrirLien(context, adresse),
    style: TextButton.styleFrom(
      foregroundColor: Z.base.dispoOui.$1,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    icon: const Icon(Icons.open_in_new_rounded, size: 16),
    label: Text(libelle, style: Textes.inter(13, FontWeight.w600, couleur: Z.base.dispoOui.$1)),
  );
}
