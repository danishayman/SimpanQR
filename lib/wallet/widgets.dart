import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../vault/vault.dart';
import 'banks.dart';

/// iOS has no way to swipe inside a widget, so only Android has one.
bool get hasWidgets => defaultTargetPlatform == TargetPlatform.android;

/// What one widget shows: favorites, a section, or hand-picked cards.
/// Favorites and sections follow later changes to the wallet.
class Choice {
  const Choice.favorites() : section = null, ids = const {}, favorites = true;
  const Choice.of(Section this.section) : ids = const {}, favorites = false;
  const Choice.only(this.ids) : section = null, favorites = false;

  final bool favorites;
  final Section? section;
  final Set<String> ids;

  static Choice read(String text) {
    final at = text.indexOf(':');
    final value = text.substring(at + 1);
    return switch (at < 0 ? text : text.substring(0, at)) {
      'favorites' => const Choice.favorites(),
      'section' => Choice.of(Section.values.byName(value)),
      'cards' => Choice.only({...value.split(',').where((s) => s.isNotEmpty)}),
      _ => throw const FormatException(),
    };
  }

  @override
  String toString() =>
      favorites
          ? 'favorites'
          : section != null
          ? 'section:${section!.name}'
          : 'cards:${ids.join(',')}';

  List<CardData> from(List<CardData> cards) => [
    for (final c in cards)
      if (favorites
          ? c.favorite
          : section != null
          ? c.section == section
          : ids.contains(c.id))
        c,
  ];
}

/// The codes and how to dress them. Labels, display names and payload text
/// stay in the vault, because a widget is outside the app lock.
Future<List<Map<String, Object?>>> widgetCards(List<CardData> cards) async {
  final rows = <Map<String, Object?>>[];
  for (final card in cards) {
    final style = styleFor(card);
    Uint8List? logo;
    if (style.logo != null) {
      final data = await rootBundle.load(style.asset);
      logo = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    rows.add({
      'png': card.code.png,
      'bank': style.name,
      'logo': logo,
      'start': style.start.toARGB32(),
      'end': style.end.toARGB32(),
      'ink': style.footInk.toARGB32(),
      'national': isDuitNow(card),
    });
  }
  return rows;
}

Future<void> publishWidget(int id, Choice choice, List<CardData> cards) async =>
    bridge.invokeMethod<void>('widget', {
      'id': id,
      'choice': '$choice',
      'cards': await widgetCards(choice.from(cards)),
    });

/// Brings every placed widget up to date with the wallet.
Future<void> publishWidgets(List<CardData> cards) async {
  if (!hasWidgets) return;
  final placed = await bridge.invokeMapMethod<int, String>('widgets');
  Object? problem;
  for (final MapEntry(:key, :value) in (placed ?? const {}).entries) {
    // One widget failing must not leave the others out of date.
    try {
      await publishWidget(key, Choice.read(value), cards);
    } catch (e) {
      problem = e;
    }
  }
  if (problem != null) throw StateError('$problem');
}
