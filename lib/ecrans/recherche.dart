// Recherche commune : `zimb_recherche` (Supabase) couvre tv, play et cine.
// news n'y est pas encore : l'écran le signale, sans le contourner.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../donnees/api.dart';
import '../donnees/depot.dart';
import '../donnees/modeles.dart';
import '../theme/jetons.dart';
import '../widgets/communs.dart';
import 'cartes.dart';

/// Catégories couvertes par la recherche commune.
const projetsRecherche = {'tv', 'play', 'cine'};

class RechercheEcran extends StatefulWidget {
  const RechercheEcran({super.key});

  @override
  State<RechercheEcran> createState() => _RechercheEcranState();
}

class _RechercheEcranState extends State<RechercheEcran> {
  final _texte = TextEditingController();
  Timer? _attente;
  String _q = '';
  String? _filtre;
  bool _enCours = false;
  String? _erreur;
  List<ZimbElement> _resultats = const [];
  int _demande = 0;

  @override
  void dispose() {
    _attente?.cancel();
    _texte.dispose();
    super.dispose();
  }

  void _taper(String t) {
    _attente?.cancel();
    _attente = Timer(const Duration(milliseconds: 350), () => _chercher(t.trim()));
  }

  Future<void> _chercher(String q) async {
    if (q == _q && _erreur == null) return;
    _q = q;
    final n = ++_demande;
    if (q.length < 2) {
      setState(() {
        _resultats = const [];
        _erreur = null;
        _enCours = false;
      });
      return;
    }
    setState(() => _enCours = true);
    try {
      final r = await context.read<Depot>().api.rechercher(q, lim: 60);
      if (!mounted || n != _demande) return;
      setState(() {
        _resultats = r;
        _erreur = null;
        _enCours = false;
      });
    } on ErreurApi {
      if (!mounted || n != _demande) return;
      setState(() {
        _erreur = 'Recherche indisponible pour l’instant (hors ligne ?).';
        _enCours = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final depot = context.watch<Depot>();
    final index = depot.index;
    final categories = index?.categories ?? const <Categorie>[];
    final parProjet = <String, List<ZimbElement>>{};
    for (final e in _resultats) {
      parProjet.putIfAbsent(e.projet, () => []).add(e);
    }
    final groupes = [
      for (final c in categories)
        if (parProjet.containsKey(c.id) && (_filtre == null || _filtre == c.id)) (c, parProjet[c.id]!),
    ];
    final horsRecherche = categories.where((c) => !projetsRecherche.contains(c.id)).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: ChampRecherche(
                controleur: _texte,
                indication: 'Un film, un jeu, une séance…',
                fort: true,
                autofocus: true,
                onChange: _taper,
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                children: [
                  _Filtre(
                    libelle: 'Tout',
                    nombre: _q.length >= 2 ? '${_resultats.length}' : null,
                    actif: _filtre == null,
                    onTap: () => setState(() => _filtre = null),
                  ),
                  for (final c in categories)
                    _Filtre(
                      libelle: c.nom,
                      encre: c.encre,
                      nombre: !projetsRecherche.contains(c.id)
                          ? 'bientôt'
                          : (_q.length >= 2 ? '${parProjet[c.id]?.length ?? 0}' : null),
                      actif: _filtre == c.id,
                      onTap: projetsRecherche.contains(c.id)
                          ? () => setState(() => _filtre = _filtre == c.id ? null : c.id)
                          : null,
                    ),
                ],
              ),
            ),
            if (_enCours) LinearProgressIndicator(minHeight: 2, color: Z.encre, backgroundColor: Colors.transparent),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  if (_erreur != null)
                    MessageEtat(
                      _erreur!,
                      icone: Icons.cloud_off_rounded,
                      action: OutlinedButton(onPressed: () => _chercher(_q), child: const Text('Réessayer')),
                    )
                  else if (_q.length < 2)
                    const MessageEtat(
                      'Cherchez un titre, un genre, un éditeur…\ndans le streaming, les jeux et le ciné.',
                      icone: Icons.search_rounded,
                    )
                  else if (!_enCours && _resultats.isEmpty)
                    MessageEtat('Aucun résultat pour « $_q ».', icone: Icons.search_off_rounded),
                  for (final (c, liste) in groupes) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 8),
                      child: Row(
                        children: [
                          Expanded(child: Surtitre('${c.nom} · ${liste.length}', couleur: c.encre)),
                          if (_filtre == null && liste.length > 3)
                            TextButton(
                              onPressed: () => setState(() => _filtre = c.id),
                              child: Text('Voir tout', style: Textes.inter(13, FontWeight.w600, couleur: c.encre)),
                            ),
                        ],
                      ),
                    ),
                    for (final e in (_filtre == null ? liste.take(3) : liste))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: carteCourte(
                          context,
                          depot.element(e.id) ?? e,
                          contexteDe(depot, c.id),
                          sousTitre: (e.type == 'film' || e.type == 'serie') && c.id == 'tv'
                              ? (e.description ?? e.sousTitre)
                              : e.sousTitre,
                        ),
                      ),
                  ],
                  if (horsRecherche.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded, size: 16, color: Z.encreDouce),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${horsRecherche.map((c) => c.nom).join(', ')} : pas encore dans la recherche commune. '
                              'Leur catalogue a sa propre recherche.',
                              style: Textes.petit,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Filtre extends StatelessWidget {
  const _Filtre({required this.libelle, required this.actif, this.onTap, this.nombre, this.encre});
  final String libelle;
  final bool actif;
  final VoidCallback? onTap;
  final String? nombre;
  final Color? encre;

  @override
  Widget build(BuildContext context) {
    final inactif = onTap == null && !actif;
    final couleur = actif ? Colors.white : (inactif ? Z.encrePale : (encre ?? Z.encre));
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: actif ? Z.encre : Z.surface,
        shape: StadiumBorder(side: actif ? BorderSide.none : BorderSide(color: Z.trait12)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              child: Text.rich(
                TextSpan(
                  text: libelle,
                  children: [
                    if (nombre != null)
                      TextSpan(
                        text: ' $nombre',
                        style: TextStyle(fontWeight: FontWeight.w500, color: couleur.withValues(alpha: 0.75)),
                      ),
                  ],
                ),
                style: Textes.inter(13.5, FontWeight.w600, couleur: couleur),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
