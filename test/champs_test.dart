import 'package:flutter_test/flutter_test.dart';
import 'package:zimb/donnees/champs.dart';
import 'package:zimb/donnees/magasin.dart';
import 'package:zimb/donnees/modeles.dart';
import 'package:zimb/donnees/visites.dart';
import 'package:zimb/outils/dates.dart';

void main() {
  final json = <String, dynamic>{
    'id': 'tv:movie-1',
    'type': 'film',
    'dispo_nc': true,
    'details': {
      'genres': ['Drame', 'Crime'],
      'plateformes': [
        {'nom': 'Netflix'},
        {'nom': 'Max'},
      ],
      'prochaines_seances': [
        {'cinema': 'cc', 'version': 'VF'},
        {'cinema': 'or', 'version': 'VOST'},
      ],
      'popularite': 12.5,
      'rien': null,
    },
  };

  group('valeursChamp', () {
    test('liste en feuille', () => expect(valeursChamp(json, 'details.genres'), ['Drame', 'Crime']));
    test('parcours de liste', () {
      expect(valeursChamp(json, 'details.plateformes[].nom'), ['Netflix', 'Max']);
      expect(valeursChamp(json, 'details.prochaines_seances[].cinema'), ['cc', 'or']);
    });
    test('booléen et nombre', () {
      expect(valeursChamp(json, 'dispo_nc'), [true]);
      expect(valeurChamp(json, 'details.popularite'), 12.5);
    });
    test('absent ou nul', () {
      expect(valeursChamp(json, 'details.rien'), isEmpty);
      expect(valeursChamp(json, 'details.inconnu[].x'), isEmpty);
    });
  });

  test('slug : même règle que fiches.slug()', () {
    expect(slug('tv:movie-1396'), 'movie-1396');
    expect(slug('play:steam:5165390'), 'steam-5165390');
    expect(slug('play:promo:steam:1222140'), 'promo-steam-1222140');
    expect(slug('cine:15/18'), '15-18');
    expect(slug('play:com.exemple'), 'com.exemple');
  });

  test('adresse de la fiche : page, sinon modèle de la catégorie', () {
    final c = Categorie.fromJson({'id': 'tv', 'fiche': 'https://tv.zimb.app/f/<slug>/'});
    expect(adresseFiche(ZimbElement({'id': 'tv:tv-1396'}), c), 'https://tv.zimb.app/f/tv-1396/');
    expect(adresseFiche(ZimbElement({'id': 'tv:x', 'page': 'https://p'}), c), 'https://p');
  });

  test('tri : valeurs absentes à la fin, dans les deux sens', () {
    final l = [3, null, 1, 2];
    l.sort((a, b) => comparerValeurs(a, b, croissant: false));
    expect(l, [3, 2, 1, null]);
    l.sort((a, b) => comparerValeurs(a, b, croissant: true));
    expect(l, [1, 2, 3, null]);
  });

  test('dates de Nouméa', () {
    // Une heure de séance sans fuseau est une heure de Nouméa (UTC+11).
    expect(lireDate('2026-11-29T20:30'), DateTime.utc(2026, 11, 29, 9, 30));
    expect(lireDate('2026-11-29T06:31:00+00:00'), DateTime.utc(2026, 11, 29, 6, 31));
    expect(jourNoumea(DateTime.utc(2026, 11, 29, 14)), '2026-11-30');
  });

  group('visites et découpage de l’accueil (logique du hub)', () {
    final maintenant = DateTime.utc(2026, 11, 29, 8);
    Nouveaute n(int heuresAvant) => Nouveaute(
      ajouteLe: maintenant.subtract(Duration(hours: heuresAvant)),
      element: ZimbElement({'id': 'tv:$heuresAvant'}),
    );

    test('première visite : toute la semaine est nouvelle ; la suivante part de la précédente', () async {
      final magasin = MagasinMemoire();
      var t = maintenant;
      final v = Visites(magasin, horloge: () => t);
      await v.ouvrir();
      expect(v.reference, isNull);
      expect(v.estNeuf(n(100)), isTrue);

      t = maintenant.add(const Duration(days: 1));
      await v.ouvrir();
      expect(v.reference, maintenant);
      expect(
        v.estNeuf(Nouveaute(ajouteLe: maintenant.add(const Duration(hours: 1)), element: ZimbElement({}))),
        isTrue,
      );
      expect(v.estNeuf(n(1)), isFalse);

      await v.marquerVu();
      expect(
        v.estNeuf(Nouveaute(ajouteLe: maintenant.add(const Duration(hours: 2)), element: ZimbElement({}))),
        isFalse,
      );
    });

    test('retour au premier plan après une heure : nouvelle visite', () async {
      var t = maintenant;
      final v = Visites(MagasinMemoire(), horloge: () => t);
      await v.ouvrir();
      v.enArrierePlan();
      t = t.add(const Duration(minutes: 20));
      expect(await v.auPremierPlan(), isFalse);
      v.enArrierePlan();
      t = t.add(const Duration(hours: 2));
      expect(await v.auPremierPlan(), isTrue);
      expect(v.reference, maintenant);
    });

    test('6 au plus, « déjà vu » pour compléter, reste à voir', () {
      final liste = [for (var i = 1; i <= 10; i++) n(i * 10)];
      bool neuf(Nouveaute x) => x.ajouteLe.isAfter(maintenant.subtract(const Duration(hours: 35)));
      final s = SectionNouveautes.decouper(liste, neuf);
      expect(s.nbNeufs, 3);
      expect(s.neufs, hasLength(3));
      expect(s.vus, hasLength(3));
      expect(s.reste, 4);

      final rien = SectionNouveautes.decouper(liste, (_) => false);
      expect(rien.neufs, isEmpty);
      expect(rien.vus, hasLength(6));

      final tout = SectionNouveautes.decouper(liste, neuf, tout: true);
      expect(tout.neufs.length + tout.vus.length, 10);
      expect(tout.reste, 0);
    });
  });
}
