import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ouvre une adresse hors de l'appli (plateforme, Play Store, réservation,
/// article, YouTube). Rien ne s'ouvre sans un geste de l'utilisateur.
Future<void> ouvrirLien(BuildContext context, String? adresse) async {
  final uri = adresse == null ? null : Uri.tryParse(adresse);
  final messager = ScaffoldMessenger.maybeOf(context);
  if (uri == null || !uri.hasScheme) {
    messager?.showSnackBar(const SnackBar(content: Text('Lien indisponible.')));
    return;
  }
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) {
    messager?.showSnackBar(const SnackBar(content: Text("Impossible d'ouvrir le lien.")));
  }
}

/// Page YouTube d'une vidéo : ouverte seulement au toucher.
String adresseYoutube(String id) => 'https://www.youtube.com/watch?v=$id';

/// Vignette (image fixe) d'une vidéo YouTube.
String vignetteYoutube(String id) => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
