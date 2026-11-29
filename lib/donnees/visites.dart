// « Depuis votre dernière visite » : même logique que le hub web zimb.app.
//
// La référence est la date de la visite précédente, figée pour toute la
// visite (rafraîchir ne fait pas disparaître les nouveautés) ; la visite en
// cours devient la référence de la prochaine fois. « Marquer comme vu »
// déplace la référence à maintenant. Un retour dans l'appli après plus d'une
// heure en arrière-plan compte comme une nouvelle visite.

import 'package:flutter/foundation.dart';

import 'magasin.dart';
import 'modeles.dart';

class Visites extends ChangeNotifier {
  Visites(this._magasin, {DateTime Function()? horloge}) : _maintenant = horloge ?? DateTime.now;

  static const String cle = 'zimb-visite';
  static const Duration semaine = Duration(days: 7);
  static const Duration nouvelleVisiteApres = Duration(hours: 1);

  final Magasin _magasin;
  final DateTime Function() _maintenant;

  /// Date de la visite précédente ; `null` à la première visite.
  DateTime? reference;
  DateTime? _miseEnFond;

  Future<void> ouvrir() async {
    final texte = await _magasin.cache(cle);
    reference = texte == null ? null : DateTime.tryParse(texte);
    await _magasin.ecrireCache(cle, _maintenant().toUtc().toIso8601String());
    notifyListeners();
  }

  Future<void> marquerVu() async {
    reference = _maintenant().toUtc();
    await _magasin.ecrireCache(cle, reference!.toIso8601String());
    notifyListeners();
  }

  void enArrierePlan() => _miseEnFond = _maintenant();

  /// Retour au premier plan : nouvelle visite après une longue absence.
  Future<bool> auPremierPlan() async {
    final fond = _miseEnFond;
    _miseEnFond = null;
    if (fond != null && _maintenant().difference(fond) >= nouvelleVisiteApres) {
      await ouvrir();
      return true;
    }
    return false;
  }

  DateTime get debutSemaine => _maintenant().subtract(semaine);

  /// Ce qui est arrivé après cette date est « nouveau ».
  DateTime get depuis => reference ?? debutSemaine;

  bool estNeuf(Nouveaute n) => n.ajouteLe.isAfter(depuis);
}

/// Découpage d'une section de l'accueil, comme le hub web : d'abord les
/// nouveautés (6 au plus), puis « Déjà vu cette semaine » pour compléter, et
/// le nombre restant pour « Voir les N autres de la semaine ».
class SectionNouveautes {
  const SectionNouveautes({
    required this.neufs,
    required this.vus,
    required this.nbNeufs,
    required this.reste,
  });

  final List<Nouveaute> neufs;
  final List<Nouveaute> vus;
  final int nbNeufs;
  final int reste;

  static const int montrer = 6;

  factory SectionNouveautes.decouper(
    List<Nouveaute> liste,
    bool Function(Nouveaute) estNeuf, {
    bool tout = false,
  }) {
    final neufs = liste.where(estNeuf).toList();
    final vus = liste.where((x) => !estNeuf(x)).toList();
    final voirNeufs = tout ? neufs : neufs.take(montrer).toList();
    final placeVus = tout
        ? vus.length
        : [montrer - voirNeufs.length, neufs.isEmpty ? 3 : 0].reduce((a, b) => a > b ? a : b);
    final voirVus = vus.take(placeVus).toList();
    return SectionNouveautes(
      neufs: voirNeufs,
      vus: voirVus,
      nbNeufs: neufs.length,
      reste: liste.length - voirNeufs.length - voirVus.length,
    );
  }
}
