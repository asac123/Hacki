import 'dart:convert';

import 'package:flutter_feather_icons/flutter_feather_icons.dart';
import 'package:material_ui/material_ui.dart' show IconData, Icons;

/// Names are persisted, so keep them stable when changing labels or icons.
enum ItemMenuAction {
  viewProfile('查看资料', icon: Icons.account_circle),
  searchOnHackerNews('在 HN 搜索', icon: Icons.search),
  searchInThread('在帖子内搜索', icon: Icons.manage_search),
  reply('回复', icon: Icons.message),
  upvote('赞', icon: Icons.thumb_up_off_alt_outlined),
  downvote('踩', icon: Icons.thumb_down_off_alt_outlined),
  favorite('收藏', icon: Icons.favorite_border),
  share('分享', icon: FeatherIcons.share),
  flag('举报', icon: Icons.local_police),
  block('屏蔽', icon: Icons.visibility_off),
  viewInSeparateThread('在新帖子中查看', icon: Icons.list),
  viewInBrowser('在浏览器打开', icon: Icons.open_in_browser);

  const ItemMenuAction(this.description, {required this.icon});

  final String description;
  final IconData icon;
}

/// Keeps hidden actions in the order so enabling one restores its position.
class ItemMenuConfiguration {
  ItemMenuConfiguration({
    Iterable<ItemMenuAction> order = ItemMenuAction.values,
    Iterable<ItemMenuAction> disabled = const <ItemMenuAction>[],
  }) : order = List<ItemMenuAction>.unmodifiable(<ItemMenuAction>{
         ...order,
         ...ItemMenuAction.values,
       }),
       disabled = Set<ItemMenuAction>.unmodifiable(disabled);

  factory ItemMenuConfiguration.fromString(String value) {
    try {
      final Object? decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic>) {
        return ItemMenuConfiguration();
      }

      Iterable<ItemMenuAction> readActions(Object? names) {
        if (names is! List<dynamic>) return const <ItemMenuAction>[];

        return names.expand((dynamic name) {
          return ItemMenuAction.values.where(
            (ItemMenuAction action) => action.name == name,
          );
        });
      }

      return ItemMenuConfiguration(
        order: readActions(decoded['order']),
        disabled: readActions(decoded['disabled']),
      );
    } on FormatException {
      return ItemMenuConfiguration();
    }
  }

  final List<ItemMenuAction> order;
  final Set<ItemMenuAction> disabled;

  List<ItemMenuAction> get enabledActions => order
      .where((ItemMenuAction action) => !disabled.contains(action))
      .toList(growable: false);

  ItemMenuConfiguration withOrder(Iterable<ItemMenuAction> order) =>
      ItemMenuConfiguration(order: order, disabled: disabled);

  ItemMenuConfiguration withEnabled(
    ItemMenuAction action, {
    required bool enabled,
  }) {
    final Set<ItemMenuAction> updated = <ItemMenuAction>{...disabled};
    if (enabled) {
      updated.remove(action);
    } else {
      updated.add(action);
    }
    return ItemMenuConfiguration(order: order, disabled: updated);
  }

  String encode() => jsonEncode(<String, List<String>>{
    'order': order.map((ItemMenuAction action) => action.name).toList(),
    'disabled': disabled.map((ItemMenuAction action) => action.name).toList(),
  });
}
