// Dates à l'heure de Nouméa (UTC+11 toute l'année, sans heure d'été), quel
// que soit le fuseau du téléphone.

import 'package:intl/intl.dart';

const Duration decalageNoumea = Duration(hours: 11);

/// Lit une date ISO. Une date sans fuseau (« 2026-11-29T20:30 », séances de
/// cinéma) est une heure de Nouméa ; une date seule (« 2026-11-29 ») est
/// prise à midi, heure de Nouméa.
DateTime? lireDate(String? iso) {
  if (iso == null || iso.isEmpty) return null;
  final avecFuseau = RegExp(r'(Z|[+-]\d\d:?\d\d)$').hasMatch(iso);
  if (avecFuseau) return DateTime.tryParse(iso)?.toUtc();
  final texte = iso.length == 10 ? '${iso}T12:00' : iso;
  final naif = DateTime.tryParse('${texte}Z');
  return naif?.subtract(decalageNoumea);
}

/// La même date, exprimée en heure de Nouméa (dans un DateTime « UTC » dont
/// les champs sont ceux de l'heure locale de Nouméa : à formater seulement).
DateTime enNoumea(DateTime d) => d.toUtc().add(decalageNoumea);

/// Jour de Nouméa (AAAA-MM-JJ) d'une date.
String jourNoumea(DateTime d) => DateFormat('yyyy-MM-dd').format(enNoumea(d));

String heureNoumea(DateTime d) => DateFormat('HH:mm').format(enNoumea(d));

/// « à l'instant », « il y a 3 h », sinon « dim. 29 nov. » (comme le hub web).
String quand(DateTime d, {DateTime? maintenant}) {
  final m = maintenant ?? DateTime.now();
  final heures = m.difference(d).inMinutes / 60;
  if (heures < 1) return "à l'instant";
  if (heures < 24) return 'il y a ${heures.round()} h';
  return DateFormat('EEE d MMM', 'fr_FR').format(enNoumea(d));
}

/// « il y a 35 min », « il y a 2 h », « hier », « le 26 nov. » (fraîcheur des actus).
String fraicheur(DateTime d, {DateTime? maintenant}) {
  final m = maintenant ?? DateTime.now();
  final minutes = m.difference(d).inMinutes;
  if (minutes < 1) return "à l'instant";
  if (minutes < 60) return 'il y a $minutes min';
  if (minutes < 24 * 60) {
    final h = minutes ~/ 60, r = minutes % 60;
    return r >= 5 && h < 6 ? 'il y a $h h ${r.toString().padLeft(2, '0')}' : 'il y a $h h';
  }
  if (jourNoumea(d) == jourNoumea(m.subtract(const Duration(days: 1)))) {
    return 'hier';
  }
  return 'le ${DateFormat('d MMM', 'fr_FR').format(enNoumea(d))}';
}

/// « dimanche 29 novembre à 18:20 ».
String dateLongue(DateTime d) => DateFormat("EEEE d MMMM 'à' HH:mm", 'fr_FR').format(enNoumea(d));

/// « vendredi 27 novembre ».
String dateJour(DateTime d) => DateFormat('EEEE d MMMM', 'fr_FR').format(enNoumea(d));

/// « 29 nov. » ; avec [annee] : « 29 nov. 2026 ».
String dateCourte(DateTime d, {bool annee = false}) =>
    DateFormat(annee ? 'd MMM y' : 'd MMM', 'fr_FR').format(enNoumea(d));

/// Libellé d'un jour de séances : « Auj. », « Demain », « Mar. 1 ».
String libelleJour(String jour, {DateTime? maintenant}) {
  final m = maintenant ?? DateTime.now();
  if (jour == jourNoumea(m)) return "Aujourd'hui";
  if (jour == jourNoumea(m.add(const Duration(days: 1)))) return 'Demain';
  final d = DateTime.parse('${jour}T12:00:00Z');
  final s = DateFormat('EEE d', 'fr_FR').format(d);
  return s[0].toUpperCase() + s.substring(1);
}

/// « 2 h 21 » à partir d'une durée en minutes.
String duree(int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')}';
}

/// Nombre à la française : 19 201, 9,0.
String nombre(num n, {int decimales = 0}) =>
    NumberFormat.decimalPatternDigits(locale: 'fr_FR', decimalDigits: decimales).format(n);
