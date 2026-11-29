import 'package:flutter_test/flutter_test.dart';
import 'package:zimb/declinaisons/cine.dart';
import 'package:zimb/declinaisons/declinaison.dart';
import 'package:zimb/declinaisons/play.dart';
import 'package:zimb/donnees/cache_images.dart';
import 'package:zimb/donnees/modeles.dart';

void main() {
  test('images d’un élément : adresses du JSON, variantes grand format, vignettes YouTube', () {
    final images = imagesDe({
      'id': 'tv:movie-1',
      'image': 'https://image.tmdb.org/t/p/w342/a.jpg',
      'url': 'https://www.netflix.com/title/1',
      'details': {
        'plateformes': [
          {'nom': 'Netflix', 'logo': 'https://image.tmdb.org/t/p/w92/n.png'},
        ],
      },
      'medias': [
        {'type': 'youtube', 'id': 'abc'},
      ],
    });
    expect(images, contains('https://image.tmdb.org/t/p/w342/a.jpg'));
    expect(images, contains('https://image.tmdb.org/t/p/w780/a.jpg'));
    expect(images, contains('https://image.tmdb.org/t/p/w780/n.png'));
    expect(images, contains('https://i.ytimg.com/vi/abc/hqdefault.jpg'));
  });

  test('variantes grand format des sources', () {
    expect(imageGrande('https://cinecity.nc/movie/poster/x/fr/small'), 'https://cinecity.nc/movie/poster/x/fr/medium');
    expect(
      imageGrande('https://shared.akamai.steamstatic.com/a/ss_1.600x338.jpg?t=1'),
      'https://shared.akamai.steamstatic.com/a/ss_1.1920x1080.jpg?t=1',
    );
    expect(
      imageGrande('https://play-lh.googleusercontent.com/i=w256-h256'),
      'https://play-lh.googleusercontent.com/i=w480-h480',
    );
    expect(imageGrande('https://cine.zimb.app/affiches/a.webp'), 'https://cine.zimb.app/affiches/a.webp');
  });

  mainLegeres();
}

const _legeres = 'https://tsjehdeifdpdzyzzdhup.supabase.co/storage/v1/object/public/images';

void mainLegeres() {
  final index = ZimbIndex.fromJson({
    'categories': [
      {'id': 'play', 'nom': 'Jeux'},
      {'id': 'cine', 'nom': 'Ciné'},
    ],
  });
  ContexteZimb ctx(String id) =>
      ContexteZimb(index: index, categorie: index.categorie(id), maintenant: DateTime.utc(2026, 11, 29));

  test('versions légères : details.images, adresses http seulement', () {
    final e = ZimbElement({
      'id': 'play:a',
      'details': {
        'images': {'carre': '$_legeres/play/a/icone-480.webp?v=1', 'paysage': null, 'portrait': 3},
      },
    });
    expect(e.images, {'carre': '$_legeres/play/a/icone-480.webp?v=1'});
    // gardées dans le cache tant que l'élément est là (purge de l'appli)
    expect(imagesDe(e.json), contains('$_legeres/play/a/icone-480.webp?v=1'));
    expect(ZimbElement({'id': 'tv:1', 'details': <String, dynamic>{}}).images, isEmpty);
    expect(ZimbElement({'id': 'news:1'}).images, isEmpty);
  });

  test('jeux : carré et bannière légers d’abord, sinon les images des boutiques', () {
    const d = DeclinaisonJeux();
    final icone = 'https://play-lh.googleusercontent.com/i=w256-h256';
    final leger = ZimbElement({
      'id': 'play:a',
      'image': icone,
      'details': {
        'plateforme': 'Android',
        'banniere': 'https://play-lh.googleusercontent.com/b=w1024',
        'images': {
          'carre': '$_legeres/play/a/icone-480.webp?v=1',
          'paysage': '$_legeres/play/a/banniere-1024.webp?v=2',
        },
      },
    });
    expect(d.affiche(leger, ctx('play')).image, '$_legeres/play/a/icone-480.webp?v=1');
    expect(d.affiche(leger, ctx('play')).ratio, 1);
    expect(d.imageEntete(leger), '$_legeres/play/a/banniere-1024.webp?v=2');

    final ancien = ZimbElement({
      'id': 'play:b',
      'image': icone,
      'details': {'plateforme': 'Android', 'banniere': 'https://play-lh.googleusercontent.com/b=w1024'},
    });
    expect(d.affiche(ancien, ctx('play')).image, 'https://play-lh.googleusercontent.com/i=w480-h480');
    expect(d.imageEntete(ancien), 'https://play-lh.googleusercontent.com/b=w1024');

    final pc = ZimbElement({
      'id': 'play:steam:1',
      'image': 'https://shared.akamai.steamstatic.com/h.jpg',
      'details': {
        'plateforme': 'PC',
        'captures': ['https://shared.akamai.steamstatic.com/ss_1.600x338.jpg'],
      },
    });
    expect(d.affiche(pc, ctx('play')).image, 'https://shared.akamai.steamstatic.com/ss_1.1920x1080.jpg');
  });

  test('ciné : affiche légère d’abord, sinon celle des salles en grand', () {
    const d = DeclinaisonCine();
    final details = {'affiche': 'https://cinecity.nc/movie/poster/x/fr/small'};
    final leger = ZimbElement({
      'id': 'cine:a',
      'image': 'https://cine.zimb.app/affiches/a.webp',
      'details': {
        ...details,
        'images': {'portrait': '$_legeres/cine/a/affiche-600.webp?v=3'},
      },
    });
    expect(d.affiche(leger, ctx('cine')).image, '$_legeres/cine/a/affiche-600.webp?v=3');
    expect(d.imageEntete(leger), '$_legeres/cine/a/affiche-600.webp?v=3');
    final ancien = ZimbElement({'id': 'cine:b', 'image': 'https://cine.zimb.app/affiches/b.webp', 'details': details});
    expect(d.affiche(ancien, ctx('cine')).image, 'https://cinecity.nc/movie/poster/x/fr/medium');
  });
}
