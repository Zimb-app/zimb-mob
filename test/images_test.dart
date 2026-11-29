import 'package:flutter_test/flutter_test.dart';
import 'package:zimb/donnees/cache_images.dart';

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
      'https://play-lh.googleusercontent.com/i=w384-h384',
    );
    expect(imageGrande('https://cine.zimb.app/affiches/a.webp'), 'https://cine.zimb.app/affiches/a.webp');
  });
}
