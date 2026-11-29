import 'package:flutter_test/flutter_test.dart';
import 'package:zimb/widgets/mention.dart';

void main() {
  test('logo TMDB : les règles de classe de <style> deviennent des attributs', () {
    const svg =
        '<svg><defs><style>.cls-1{fill:url(#linear-gradient);}</style><linearGradient id="linear-gradient"/></defs>'
        '<path class="cls-1" d="M0,0"/></svg>';
    final sortie = svgSansStyle(svg);
    expect(sortie, isNot(contains('<style')));
    expect(sortie, contains('<path fill="url(#linear-gradient)" d="M0,0"/>'));
  });
}
