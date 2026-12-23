import '../vault/vault.dart';
import 'package:flutter/services.dart';
import 'banks.dart';

/// What home-screen widgets may show: opted-in codes and how to dress them.
/// Labels, display names, categories and payload text stay in the vault.
Future<List<Map<String, Object?>>> widgetCards(List<CardData> cards) async {
  final logos = <String, Uint8List>{};
  final rows = <Map<String, Object?>>[];
  for (final card in cards.where((c) => c.playlists.isNotEmpty)) {
    final style = styleFor(card);
    if (style.logo != null && !logos.containsKey(style.asset)) {
      final data = await rootBundle.load(style.asset);
      logos[style.asset] = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
    }
    rows.add({
      'lists': card.playlists,
      'png': card.code.png,
      'bank': style.name,
      'logo': style.logo == null ? null : logos[style.asset],
      'start': style.start.toARGB32(),
      'end': style.end.toARGB32(),
      'ink': style.footInk.toARGB32(),
      'national': isDuitNow(card),
    });
  }
  return rows;
}
