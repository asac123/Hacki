import 'package:flutter_feather_icons/flutter_feather_icons.dart';
import 'package:material_ui/material_ui.dart' show IconData, Icons;

enum SlideAction {
  upvote('赞', icon: Icons.thumb_up),
  downvote('踩', icon: Icons.thumb_down),
  timeMachine('时光机', icon: Icons.av_timer),
  goToParent('回到父评论', icon: Icons.arrow_upward),
  viewProfile('查看资料', icon: Icons.account_circle),
  searchOnHackerNews('在 HN 搜索', icon: Icons.search),
  searchInThread('在帖子内搜索', icon: Icons.manage_search),
  favorite('收藏', icon: Icons.favorite),
  share('分享', icon: FeatherIcons.share),
  viewInBrowser('在浏览器打开', icon: Icons.open_in_browser),
  reply('回复', icon: Icons.message),
  viewInSeparateThread('在新帖子中查看', icon: Icons.list),
  goToRoot('回到根评论', icon: Icons.vertical_align_top);

  const SlideAction(this.description, {required this.icon});

  /// The order in which actions are offered to the user, following the
  /// "more" bottom sheet. Preferences store [index], so the declaration
  /// order above must stay append-only.
  static const List<SlideAction> displayOrder = <SlideAction>[
    viewProfile,
    searchOnHackerNews,
    searchInThread,
    reply,
    upvote,
    downvote,
    favorite,
    share,
    viewInSeparateThread,
    viewInBrowser,
    timeMachine,
    goToParent,
    goToRoot,
  ];

  final String description;
  final IconData icon;

  @override
  String toString() => description;
}
