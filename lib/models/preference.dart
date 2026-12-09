import 'dart:io';

import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_material_color_picker/flutter_material_color_picker.dart';
import 'package:hacki/config/router.dart';
import 'package:hacki/models/models.dart';
import 'package:hacki/styles/palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:responsive_builder/responsive_builder.dart';

extension PreferenceDependenciesExtension on Set<Preference<dynamic>> {
  bool satisfy(Iterable<Preference<dynamic>> preferences) {
    for (final Preference<dynamic> dependency in this) {
      final Preference<dynamic>? concreteDependency = preferences
          .singleWhereOrNull(
            (Preference<dynamic> pref) => pref.key == dependency.key,
          );
      if (concreteDependency?.val != dependency.val) {
        return false;
      }
    }
    return true;
  }
}

abstract final class Preference<T> extends Equatable with SettingsDisplayable {
  const Preference({required this.val});

  final T val;

  String get key;

  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{};

  Preference<T> copyWith({required T? val});

  static final List<Preference<dynamic>> allPreferences =
      UnmodifiableListView<Preference<dynamic>>(<Preference<dynamic>>[
        /// Order of these preferences does not matter.
        FetchModePreference(),
        CommentsOrderPreference(),
        FontPreference(),
        FontSizePreference(),
        TabOrderPreference(),
        StoryMarkingModePreference(),
        AppColorPreference(),
        DateFormatPreference(),
        HackerNewsDataSourcePreference(),
        const TextScaleFactorPreference(),
        LeadingActionPreference(),
        SecondaryActionPreference(),
        TrailingActionPreference(),
        const SwappedSlidePanesPreference(),
        const ItemMenuActionsPreference(),

        ///
        /// !!! NOTE !!!
        /// The order of items below matters and
        /// reflects the order on in-app settings screen.
        ///
        const RichStoryTilePreference(),
        const RichStoryTileImageDisplayPreference(),
        const PreviewImageAlignmentPreference(),
        const ExpandTileForLongerTextPreference(),
        const IndexedStoryTilePreference(),
        const FaviconModePreference(),
        const MetadataModePreference(),
        const StoryUrlModePreference(),
        const DividerPreference(),
        const DividerPlaceholder(label: '翻译'),
        const AutoTranslateTitlesPreference(),
        const AutoTranslateCommentsPreference(),

        /// Divider.
        const HideStoryInsteadOfMarkingGray(),
        const MarkReadStoriesModePreference(),

        /// Divider.
        const ManualPaginationPreference(),
        const NotificationModePreference(),
        const SwipeGesturePreference(),
        const DividerPlaceholder(label: '帖子'),
        const CompactCollapsedTile(),
        const HighlightNewComments(),
        const PersistCollapseStateAcrossSessions(),
        const PreserveCollapseStateAfterScreenExit(),
        const ReaderModePreference(),
        const SplitViewPreference(),
        const CollapseModePreference(),
        const CustomTabPreference(),
        const WebViewBottomSheetPreference(),
        const DividerPlaceholder(label: '帖子内导航'),
        const SkipButtonsPreference(),
        const HistoryButtonsPreference(),
        const CombineHistoryButtonsPreference(),
        const SkipButtonsIgnoreCollapsedCommentsPreference(),
        const DividerPlaceholder(label: '外观与体验'),
        const EyeCandyPreference(),
        const DynamicColorPreference(),
        const HackerNewsThemePreference(),
        const HapticFeedbackPreference(),
        const TrueDarkModePreference(),
        const DevMode(),
      ]);

  @override
  List<Object?> get props => <Object?>[key];
}

final class DividerPlaceholder extends Preference<void> {
  const DividerPlaceholder({required this.label}) : super(val: null);

  final String label;

  @override
  Preference<void> copyWith({required void val}) {
    throw UnimplementedError();
  }

  @override
  String get key => '';

  @override
  String get title => throw UnimplementedError();

  @override
  List<Object?> get props => <Object?>[label];
}

abstract final class BooleanPreference extends Preference<bool> {
  const BooleanPreference({required super.val});

  String? dependencyErrorMessage(Iterable<Preference<dynamic>> preferences) {
    final List<String> unmetDependencies = <String>[];

    for (final Preference<dynamic> dependency in dependencies) {
      final Preference<dynamic>? concreteDependency = preferences
          .singleWhereOrNull(
            (Preference<dynamic> pref) => pref.key == dependency.key,
          );
      if (concreteDependency?.val != dependency.val) {
        final String action = dependency.val == true ? 'enable' : 'disable';
        unmetDependencies.add('$action ${dependency.title}');
      }
    }

    if (unmetDependencies.isEmpty) {
      return null;
    }

    final String precedingDependencies = unmetDependencies
        .sublist(0, unmetDependencies.length - 1)
        .join(', ');
    final String dependencyList = switch (unmetDependencies.length) {
      1 => unmetDependencies.single,
      2 => '${unmetDependencies.first} and ${unmetDependencies.last}',
      _ => '$precedingDependencies, and ${unmetDependencies.last}',
    };
    return 'Please $dependencyList first.';
  }
}

abstract final class IntPreference extends Preference<int> {
  const IntPreference({required super.val});
}

abstract final class StringPreference extends Preference<String> {
  const StringPreference({required super.val});
}

abstract final class DoublePreference extends Preference<double> {
  const DoublePreference({required super.val});
}

final class DevMode extends BooleanPreference {
  const DevMode({bool? val}) : super(val: val ?? _devModeDefaultValue);

  static const bool _devModeDefaultValue = false;

  @override
  DevMode copyWith({required bool? val}) {
    return DevMode(val: val);
  }

  @override
  String get key => 'devMode';

  @override
  String get title => '开发者模式';

  @override
  String get subtitle => '';

  @override
  bool get isDisplayable => false;
}

final class SkipButtonsPreference extends BooleanPreference {
  const SkipButtonsPreference({bool? val})
    : super(val: val ?? _skipButtonsPreferenceDefaultValue);

  static const bool _skipButtonsPreferenceDefaultValue = true;

  @override
  SkipButtonsPreference copyWith({required bool? val}) {
    return SkipButtonsPreference(val: val);
  }

  @override
  String get key => 'skipButtonsPreference';

  @override
  String get title => '跳转按钮';

  @override
  String get subtitle =>
      '''悬浮按钮，跳到上/下一条根评论''';
}

final class HistoryButtonsPreference extends BooleanPreference {
  const HistoryButtonsPreference({bool? val})
    : super(val: val ?? _historyButtonsPreferenceDefaultValue);

  static const bool _historyButtonsPreferenceDefaultValue = true;

  @override
  HistoryButtonsPreference copyWith({required bool? val}) {
    return HistoryButtonsPreference(val: val);
  }

  @override
  String get key => 'historyButtonsPreference';

  @override
  String get title => '前进后退按钮';

  @override
  String get subtitle =>
      '''悬浮按钮，在跳过的位置之间前进后退''';
}

final class CombineHistoryButtonsPreference extends BooleanPreference {
  const CombineHistoryButtonsPreference({bool? val})
    : super(val: val ?? _combineHistoryButtonsPreferenceDefaultValue);

  static const bool _combineHistoryButtonsPreferenceDefaultValue = true;

  @override
  CombineHistoryButtonsPreference copyWith({required bool? val}) {
    return CombineHistoryButtonsPreference(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const SkipButtonsPreference(val: true),
    const HistoryButtonsPreference(val: true),
  };

  @override
  String get key => 'combineHistoryButtonsPreference';

  @override
  String get title => '合并导航按钮';

  @override
  String get subtitle =>
      '''与跳转按钮放一起；关闭后可单独拖动''';
}

final class SkipButtonsIgnoreCollapsedCommentsPreference
    extends BooleanPreference {
  const SkipButtonsIgnoreCollapsedCommentsPreference({bool? val})
    : super(
        val: val ?? _skipButtonsIgnoreCollapsedCommentsPreferenceDefaultValue,
      );

  static const bool _skipButtonsIgnoreCollapsedCommentsPreferenceDefaultValue =
      true;

  @override
  SkipButtonsIgnoreCollapsedCommentsPreference copyWith({required bool? val}) {
    return SkipButtonsIgnoreCollapsedCommentsPreference(val: val);
  }

  @override
  String get key => 'skipButtonsIgnoreCollapsedCommentsPreference';

  @override
  String get title => '跳过已折叠评论';

  @override
  String get subtitle => '''导航时跳过已折叠的评论''';
}

final class SplitViewPreference extends BooleanPreference {
  const SplitViewPreference({bool? val})
    : super(val: val ?? _splitViewPreferenceDefaultValue);

  /// Enable split view by default.
  static const bool _splitViewPreferenceDefaultValue = true;

  @override
  SplitViewPreference copyWith({required bool? val}) {
    return SplitViewPreference(val: val);
  }

  @override
  String get key => 'splitViewPreference';

  @override
  String get title => '分屏显示';

  @override
  String get subtitle =>
      '''大屏上启用分屏，重启应用生效''';

  @override
  bool get isDisplayable {
    // Recompute on every call instead of caching the first result in a
    // static variable, so the item shows or hides correctly after the
    // window size or orientation changes (tablet / desktop).
    final BuildContext? context = navigatorKey.currentContext;
    if (context != null) {
      final Size size = MediaQuery.of(context).size;
      final DeviceScreenType deviceType = getDeviceType(size);
      if (deviceType == DeviceScreenType.mobile) {
        return false;
      }
    }
    return true;
  }
}

final class EyeCandyPreference extends BooleanPreference {
  const EyeCandyPreference({bool? val})
    : super(val: val ?? _eyeCandyPreferenceDefaultValue);

  static const bool _eyeCandyPreferenceDefaultValue = false;

  @override
  EyeCandyPreference copyWith({required bool? val}) {
    return EyeCandyPreference(val: val);
  }

  @override
  String get key => 'eyeCandyPreference_2.0';

  @override
  String get title => '动态效果';

  @override
  String get subtitle => '''让界面动起来''';
}

final class HackerNewsThemePreference extends BooleanPreference {
  const HackerNewsThemePreference({bool? val})
    : super(val: val ?? _hackerNewsThemePreferenceDefaultValue);

  static const bool _hackerNewsThemePreferenceDefaultValue = false;

  @override
  HackerNewsThemePreference copyWith({required bool? val}) {
    return HackerNewsThemePreference(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const DynamicColorPreference(val: false),
  };

  @override
  String get key => 'hackerNewsThemePreference';

  @override
  String get title => 'HN 主题';

  @override
  String get subtitle => '''实验功能''';
}

final class SwipeGesturePreference extends BooleanPreference {
  const SwipeGesturePreference({bool? val})
    : super(val: val ?? _swipeGestureModeDefaultValue);

  static const bool _swipeGestureModeDefaultValue = false;

  @override
  SwipeGesturePreference copyWith({required bool? val}) {
    return SwipeGesturePreference(val: val);
  }

  @override
  String get key => 'swipeGestureMode';

  @override
  String get title => '滑动切换标签页';

  @override
  String get subtitle =>
      '''滑动切换标签；长按出菜单，双击开链接''';
}

final class NotificationModePreference extends BooleanPreference {
  const NotificationModePreference({bool? val})
    : super(val: val ?? _notificationModeDefaultValue);

  static const bool _notificationModeDefaultValue = true;

  @override
  NotificationModePreference copyWith({required bool? val}) {
    return NotificationModePreference(val: val);
  }

  @override
  String get key => 'notificationMode';

  @override
  String get title => '新回复提醒';

  @override
  String get subtitle =>
      '''每 5 分钟检查最新 15 条回复''';
}

final class CollapseModePreference extends BooleanPreference {
  const CollapseModePreference({bool? val})
    : super(val: val ?? _collapseModeDefaultValue);

  static const bool _collapseModeDefaultValue = true;

  @override
  CollapseModePreference copyWith({required bool? val}) {
    return CollapseModePreference(val: val);
  }

  @override
  String get key => 'collapseMode';

  @override
  String get title => '点任意处折叠';

  @override
  String get subtitle =>
      '''关闭后需点评论顶部才能折叠''';
}

final class IndexedStoryTilePreference extends BooleanPreference {
  const IndexedStoryTilePreference({bool? val})
    : super(val: val ?? _indexedStoryTilePreferenceDefaultValue);

  static const bool _indexedStoryTilePreferenceDefaultValue = false;

  @override
  IndexedStoryTilePreference copyWith({required bool? val}) {
    return IndexedStoryTilePreference(val: val);
  }

  @override
  String get key => 'indexedStoryTilePreference';

  @override
  String get title => '显示序号';

  @override
  String get subtitle => '在帖子卡片上显示序号';
}

/// The value deciding whether or not the story
/// tile should display link preview. Defaults to true.
final class RichStoryTilePreference extends BooleanPreference {
  const RichStoryTilePreference({bool? val})
    : super(val: val ?? _richStoryTilePreferenceDefaultValue);

  static const bool _richStoryTilePreferenceDefaultValue = true;

  @override
  RichStoryTilePreference copyWith({required bool? val}) {
    return RichStoryTilePreference(val: val);
  }

  @override
  String get key => 'displayMode';

  @override
  String get title => '富文本卡片';

  @override
  String get subtitle => '显示帖子网页预览';
}

final class PreviewImageAlignmentPreference extends BooleanPreference {
  const PreviewImageAlignmentPreference({bool? val})
    : super(val: val ?? _imageAlignmentPreferenceDefaultValue);

  /// true for left, false for right.
  static const bool _imageAlignmentPreferenceDefaultValue = true;

  @override
  PreviewImageAlignmentPreference copyWith({required bool? val}) {
    return PreviewImageAlignmentPreference(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const RichStoryTilePreference(val: true),
    const RichStoryTileImageDisplayPreference(val: true),
  };

  @override
  String get key => 'previewImageAlignmentPreference';

  @override
  String get title => '图片位置';

  @override
  String get subtitle => '';
}

/// When enabled, text on rich story tile will have the same height as
/// the preview image.
final class ExpandTileForLongerTextPreference extends BooleanPreference {
  const ExpandTileForLongerTextPreference({bool? val})
    : super(val: val ?? _expandTileForLongerTextPreferenceDefaultValue);

  static const bool _expandTileForLongerTextPreferenceDefaultValue = false;

  @override
  ExpandTileForLongerTextPreference copyWith({required bool? val}) {
    return ExpandTileForLongerTextPreference(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const RichStoryTilePreference(val: true),
  };

  @override
  String get key => 'expandTileForLongerTextPreference';

  @override
  String get title => '长文本展开';

  @override
  String get subtitle => '''给长文字留更多空间''';
}

final class RichStoryTileImageDisplayPreference extends BooleanPreference {
  const RichStoryTileImageDisplayPreference({bool? val})
    : super(val: val ?? _richStoryTileImageDisplayPreferenceDefaultValue);

  static const bool _richStoryTileImageDisplayPreferenceDefaultValue = true;

  @override
  RichStoryTileImageDisplayPreference copyWith({required bool? val}) {
    return RichStoryTileImageDisplayPreference(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const RichStoryTilePreference(val: true),
  };

  @override
  String get key => 'largeStoryTileImageDisplayPreference';

  @override
  String get title => '显示预览图';

  @override
  String get subtitle => '在卡片上显示预览图';
}

final class FaviconModePreference extends BooleanPreference {
  const FaviconModePreference({bool? val})
    : super(val: val ?? _faviconModePreferenceDefaultValue);

  static const bool _faviconModePreferenceDefaultValue = true;

  @override
  FaviconModePreference copyWith({required bool? val}) {
    return FaviconModePreference(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const RichStoryTilePreference(val: false),
  };

  @override
  String get key => 'faviconMode';

  @override
  String get title => '显示网站图标';

  @override
  String get subtitle => '在简洁卡片上显示图标';
}

final class MetadataModePreference extends BooleanPreference {
  const MetadataModePreference({bool? val})
    : super(val: val ?? _metadataModeDefaultValue);

  static const bool _metadataModeDefaultValue = true;

  @override
  MetadataModePreference copyWith({required bool? val}) {
    return MetadataModePreference(val: val);
  }

  @override
  String get key => 'metadataMode';

  @override
  String get title => '显示帖子信息';

  @override
  String get subtitle =>
      '''显示评论数和发布日期''';
}

final class StoryUrlModePreference extends BooleanPreference {
  const StoryUrlModePreference({bool? val})
    : super(val: val ?? _storyUrlModeDefaultValue);

  static const bool _storyUrlModeDefaultValue = true;

  @override
  StoryUrlModePreference copyWith({required bool? val}) {
    return StoryUrlModePreference(val: val);
  }

  @override
  String get key => 'storyUrlMode';

  @override
  String get title => '显示链接';

  @override
  String get subtitle => '''在卡片上显示链接''';
}

final class DividerPreference extends BooleanPreference {
  const DividerPreference({bool? val})
    : super(val: val ?? _dividerDefaultValue);

  static const bool _dividerDefaultValue = true;

  @override
  DividerPreference copyWith({required bool? val}) {
    return DividerPreference(val: val);
  }

  @override
  String get key => 'dividerPreference';

  @override
  String get title => '分隔线';

  @override
  String get subtitle => '''在帖子卡片之间显示分隔线''';
}

final class AutoTranslateTitlesPreference extends BooleanPreference {
  const AutoTranslateTitlesPreference({bool? val})
    : super(val: val ?? _autoTranslateTitlesDefaultValue);

  static const bool _autoTranslateTitlesDefaultValue = true;

  @override
  AutoTranslateTitlesPreference copyWith({required bool? val}) {
    return AutoTranslateTitlesPreference(val: val);
  }

  @override
  String get key => 'autoTranslateTitles';

  @override
  String get title => '自动翻译标题';

  @override
  String get subtitle => '''自动把帖子标题翻译成中文，显示在原文下方。''';
}

final class AutoTranslateCommentsPreference extends BooleanPreference {
  const AutoTranslateCommentsPreference({bool? val})
    : super(val: val ?? _autoTranslateCommentsDefaultValue);

  static const bool _autoTranslateCommentsDefaultValue = true;

  @override
  AutoTranslateCommentsPreference copyWith({required bool? val}) {
    return AutoTranslateCommentsPreference(val: val);
  }

  @override
  String get key => 'autoTranslateComments';

  @override
  String get title => '自动翻译评论';

  @override
  String get subtitle => '''自动把评论内容翻译成中文，显示在原文下方。''';
}

final class ReaderModePreference extends BooleanPreference {
  const ReaderModePreference({bool? val})
    : super(val: val ?? _readerModeDefaultValue);

  static const bool _readerModeDefaultValue = false;

  @override
  ReaderModePreference copyWith({required bool? val}) {
    return ReaderModePreference(val: val);
  }

  @override
  String get key => 'readerMode';

  @override
  String get title => 'Safari 阅读器';

  @override
  String get subtitle =>
      '''有阅读模式时直接用 Safari 打开''';

  @override
  bool get isDisplayable => Platform.isIOS;
}

final class MarkReadStoriesModePreference extends BooleanPreference {
  const MarkReadStoriesModePreference({bool? val})
    : super(val: val ?? _markReadStoriesModeDefaultValue);

  static const bool _markReadStoriesModeDefaultValue = true;

  @override
  MarkReadStoriesModePreference copyWith({required bool? val}) {
    return MarkReadStoriesModePreference(val: val);
  }

  @override
  String get key => 'markReadStoriesMode';

  @override
  String get title => '已读帖子置灰';

  @override
  String get subtitle => '已读过的帖子变灰显示';
}

/// Swipe left on home screen story tiles to hide the story instead of
/// marking it gray.
final class HideStoryInsteadOfMarkingGray extends BooleanPreference {
  const HideStoryInsteadOfMarkingGray({bool? val})
    : super(val: val ?? _hideStoryInsteadOfMarkingGray);

  static const bool _hideStoryInsteadOfMarkingGray = false;

  @override
  HideStoryInsteadOfMarkingGray copyWith({required bool? val}) {
    return HideStoryInsteadOfMarkingGray(val: val);
  }

  @override
  String get key => 'hideStoryInsteadOfMarkingGray';

  @override
  String get title => '隐藏已读帖子';

  @override
  String get subtitle =>
      '''左滑或点垃圾桶图标隐藏帖子''';
}

final class ManualPaginationPreference extends BooleanPreference {
  const ManualPaginationPreference({bool? val})
    : super(val: val ?? _paginationModeDefaultValue);

  static const bool _paginationModeDefaultValue = false;

  @override
  ManualPaginationPreference copyWith({required bool? val}) {
    return ManualPaginationPreference(val: val);
  }

  @override
  String get key => 'paginationMode';

  @override
  String get title => '手动翻页';

  @override
  String get subtitle => '''避免无尽滚动，分段加载''';
}

/// Option to keep collapse state in local persistence.
final class PersistCollapseStateAcrossSessions extends BooleanPreference {
  const PersistCollapseStateAcrossSessions({bool? val})
    : super(val: val ?? _defaultValue);

  static const bool _defaultValue = true;

  @override
  PersistCollapseStateAcrossSessions copyWith({required bool? val}) {
    return PersistCollapseStateAcrossSessions(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const PreserveCollapseStateAfterScreenExit(val: true),
  };

  @override
  String get key => 'persistCollapseStateAcrossSessions';

  @override
  String get title => '记住折叠状态';

  @override
  String get subtitle =>
      '''退出应用后仍记住折叠状态''';
}

/// Option to keep collapse state in memory.
final class PreserveCollapseStateAfterScreenExit extends BooleanPreference {
  const PreserveCollapseStateAfterScreenExit({bool? val})
    : super(val: val ?? _defaultValue);

  static const bool _defaultValue = true;

  @override
  PreserveCollapseStateAfterScreenExit copyWith({required bool? val}) {
    return PreserveCollapseStateAfterScreenExit(val: val);
  }

  @override
  String get key => 'preserveCollapseStateAfterScreenExit';

  @override
  String get title => '保留折叠状态';

  @override
  String get subtitle =>
      '''离开帖子后仍保留折叠状态''';
}

/// If enabled, collapsed comment tile won't show any comment text preview.
final class CompactCollapsedTile extends BooleanPreference {
  const CompactCollapsedTile({bool? val}) : super(val: val ?? _defaultValue);

  static const bool _defaultValue = false;

  @override
  CompactCollapsedTile copyWith({required bool? val}) {
    return CompactCollapsedTile(val: val);
  }

  @override
  String get key => 'compactCollapsedTile';

  @override
  String get title => '折叠时隐藏预览';

  @override
  String get subtitle => '''折叠的评论不显示预览文字''';
}

final class HighlightNewComments extends BooleanPreference {
  const HighlightNewComments({bool? val}) : super(val: val ?? _defaultValue);

  static const bool _defaultValue = true;

  @override
  HighlightNewComments copyWith({required bool? val}) {
    return HighlightNewComments(val: val);
  }

  @override
  String get key => 'highlightNewComments';

  @override
  String get title => '高亮新评论';

  @override
  String get subtitle => '''高亮上次来访后的新评论''';
}

/// Whether or not to use Custom Tabs for launching URLs.
/// If false, default browser will be used.
///
/// https://developer.chrome.com/docs/android/custom-tabs/
final class CustomTabPreference extends BooleanPreference {
  const CustomTabPreference({bool? val})
    : super(val: val ?? _customTabModeDefaultValue);

  static const bool _customTabModeDefaultValue = false;

  @override
  CustomTabPreference copyWith({required bool? val}) {
    return CustomTabPreference(val: val);
  }

  @override
  String get key => 'customTabPreference';

  @override
  String get title => '自定义标签页';

  @override
  String get subtitle =>
      '''用自定义标签页打开链接，否则用默认浏览器''';

  @override
  bool get isDisplayable => Platform.isAndroid;
}

final class WebViewBottomSheetPreference extends BooleanPreference {
  const WebViewBottomSheetPreference({bool? val})
    : super(val: val ?? _defaultValue);

  static const bool _defaultValue = false;

  @override
  WebViewBottomSheetPreference copyWith({required bool? val}) {
    return WebViewBottomSheetPreference(val: val);
  }

  @override
  String get key => 'webViewBottomSheetPreference';

  @override
  String get title => '网页底部弹窗';

  @override
  String get subtitle =>
      '''用可拖动的底部弹窗显示链接（实验）''';
}

final class TrueDarkModePreference extends BooleanPreference {
  const TrueDarkModePreference({bool? val})
    : super(val: val ?? _trueDarkModeDefaultValue);

  static const bool _trueDarkModeDefaultValue = false;

  @override
  TrueDarkModePreference copyWith({required bool? val}) {
    return TrueDarkModePreference(val: val);
  }

  @override
  String get key => 'trueDarkMode';

  @override
  String get title => '纯黑模式';

  @override
  String get subtitle => '真正的纯黑';
}

final class DynamicColorPreference extends BooleanPreference {
  const DynamicColorPreference({bool? val})
    : super(val: val ?? _dynamicColorPreferenceDefaultValue);

  static const bool _dynamicColorPreferenceDefaultValue = false;

  @override
  DynamicColorPreference copyWith({required bool? val}) {
    return DynamicColorPreference(val: val);
  }

  @override
  Set<Preference<dynamic>> get dependencies => <Preference<dynamic>>{
    const HackerNewsThemePreference(val: false),
  };

  @override
  String get key => 'dynamicColor';

  @override
  String get title => '动态取色';

  @override
  String get subtitle => '取自壁纸的颜色';

  @override
  bool get isDisplayable => Platform.isAndroid;
}

final class HapticFeedbackPreference extends BooleanPreference {
  const HapticFeedbackPreference({bool? val})
    : super(val: val ?? _hapticFeedbackModeDefaultValue);

  static const bool _hapticFeedbackModeDefaultValue = true;

  @override
  HapticFeedbackPreference copyWith({required bool? val}) {
    return HapticFeedbackPreference(val: val);
  }

  @override
  String get key => 'hapticFeedbackMode';

  @override
  String get title => '触感反馈';

  @override
  String get subtitle => '';
}

final class FetchModePreference extends IntPreference {
  FetchModePreference({int? val}) : super(val: val ?? _fetchModeDefaultValue);

  static final int _fetchModeDefaultValue = FetchMode.eager.index;

  @override
  FetchModePreference copyWith({required int? val}) {
    return FetchModePreference(val: val);
  }

  @override
  String get key => 'fetchMode';

  @override
  String get title => '默认加载方式';
}

final class CommentsOrderPreference extends IntPreference {
  CommentsOrderPreference({int? val})
    : super(val: val ?? _commentsOrderDefaultValue);

  static final int _commentsOrderDefaultValue = CommentsOrder.natural.index;

  @override
  CommentsOrderPreference copyWith({required int? val}) {
    return CommentsOrderPreference(val: val);
  }

  @override
  String get key => 'commentsOrder';

  @override
  String get title => '默认评论排序';
}

final class FontPreference extends IntPreference {
  FontPreference({int? val}) : super(val: val ?? _fontDefaultValue);

  static final int _fontDefaultValue = Font.robotoSlab.index;

  @override
  FontPreference copyWith({required int? val}) {
    return FontPreference(val: val);
  }

  @override
  String get key => 'font';

  @override
  String get title => '默认字体';
}

final class FontSizePreference extends IntPreference {
  FontSizePreference({int? val}) : super(val: val ?? _fontSizeDefaultValue);

  static final int _fontSizeDefaultValue = FontSize.regular.index;

  @override
  FontSizePreference copyWith({required int? val}) {
    return FontSizePreference(val: val);
  }

  @override
  String get key => 'fontSize';

  @override
  String get title => '默认字号';
}

final class TabOrderPreference extends IntPreference {
  TabOrderPreference({int? val}) : super(val: val ?? _tabOrderDefaultValue);

  static final int _tabOrderDefaultValue = StoryType.convertToSettingsValue(
    StoryType.values,
  );

  @override
  TabOrderPreference copyWith({required int? val}) {
    return TabOrderPreference(val: val);
  }

  @override
  String get key => 'tabOrder';

  @override
  String get title => '标签页顺序';
}

final class StoryMarkingModePreference extends IntPreference {
  StoryMarkingModePreference({int? val})
    : super(val: val ?? _markStoriesAsReadWhenPreferenceDefaultValue);

  static final int _markStoriesAsReadWhenPreferenceDefaultValue =
      StoryMarkingMode.tap.index;

  @override
  StoryMarkingModePreference copyWith({required int? val}) {
    return StoryMarkingModePreference(val: val);
  }

  @override
  String get key => 'storyMarkingMode';

  @override
  String get title => '标记已读时机';
}

final class AppColorPreference extends IntPreference {
  AppColorPreference({int? val}) : super(val: val ?? _appColorDefaultValue);

  static final int _appColorDefaultValue = materialColors.indexOf(
    Palette.deepOrange,
  );

  @override
  AppColorPreference copyWith({required int? val}) {
    return AppColorPreference(val: val);
  }

  @override
  String get key => 'appColor';

  @override
  String get title => '强调色';
}

final class TextScaleFactorPreference extends DoublePreference {
  const TextScaleFactorPreference({double? val})
    : super(val: val ?? _textScaleFactorDefaultValue);

  static const double _textScaleFactorDefaultValue = 1;

  @override
  TextScaleFactorPreference copyWith({required double? val}) {
    return TextScaleFactorPreference(val: val);
  }

  @override
  String get key => 'appTextScaleFactor';

  @override
  String get title => '默认文字缩放';
}

final class DateFormatPreference extends IntPreference {
  DateFormatPreference({int? val}) : super(val: val ?? _dateFormatDefaultValue);

  static final int _dateFormatDefaultValue = DateDisplayFormat.timeAgo.index;

  @override
  DateFormatPreference copyWith({required int? val}) {
    return DateFormatPreference(val: val);
  }

  @override
  String get key => 'dateFormat';

  @override
  String get title => '日期格式';
}

final class HackerNewsDataSourcePreference extends IntPreference {
  HackerNewsDataSourcePreference({int? val})
    : super(val: val ?? _hackerNewsDataSourceDefaultValue);

  static final int _hackerNewsDataSourceDefaultValue =
      HackerNewsDataSource.api.index;

  @override
  HackerNewsDataSourcePreference copyWith({required int? val}) {
    return HackerNewsDataSourcePreference(val: val);
  }

  @override
  String get key => 'hackerNewsDataSource';

  @override
  String get title => '数据源';
}

final class LeadingActionPreference extends IntPreference {
  LeadingActionPreference({int? val})
    : super(val: val ?? _leadingActionDefaultValue);

  static final int _leadingActionDefaultValue = SlideAction.upvote.index;

  @override
  LeadingActionPreference copyWith({required int? val}) {
    return LeadingActionPreference(val: val);
  }

  @override
  String get key => 'leadingAction';

  @override
  String get title => '左滑操作';
}

final class SecondaryActionPreference extends IntPreference {
  SecondaryActionPreference({int? val})
    : super(val: val ?? _secondaryActionDefaultValue);

  static final int _secondaryActionDefaultValue = SlideAction.reply.index;

  @override
  SecondaryActionPreference copyWith({required int? val}) {
    return SecondaryActionPreference(val: val);
  }

  @override
  String get key => 'secondaryAction';

  @override
  String get title => '左滑次要操作';
}

final class TrailingActionPreference extends IntPreference {
  TrailingActionPreference({int? val})
    : super(val: val ?? _trailingActionDefaultValue);

  static final int _trailingActionDefaultValue = SlideAction.timeMachine.index;

  @override
  TrailingActionPreference copyWith({required int? val}) {
    return TrailingActionPreference(val: val);
  }

  @override
  String get key => 'trailingAction';

  @override
  String get title => '右滑操作';
}

/// Whether the leading/secondary pane and the trailing pane on a comment
/// tile's slidable have been swapped to the opposite side.
/// Not displayed as a standalone switch; toggled via the swap button in
/// the slide action settings.
final class SwappedSlidePanesPreference extends BooleanPreference {
  const SwappedSlidePanesPreference({bool? val})
    : super(val: val ?? _swappedSlidePanesDefaultValue);

  static const bool _swappedSlidePanesDefaultValue = false;

  @override
  SwappedSlidePanesPreference copyWith({required bool? val}) {
    return SwappedSlidePanesPreference(val: val);
  }

  @override
  String get key => 'swappedSlidePanes';

  @override
  String get title => '交换滑动面板';

  @override
  String get subtitle => '';

  @override
  bool get isDisplayable => false;
}

/// The item bottom sheet has its own editor rather than a settings switch.
final class ItemMenuActionsPreference extends StringPreference {
  const ItemMenuActionsPreference({String? val}) : super(val: val ?? '{}');

  @override
  ItemMenuActionsPreference copyWith({required String? val}) =>
      ItemMenuActionsPreference(val: val);

  @override
  String get key => 'itemMenuActions';

  @override
  String get title => '帖子菜单操作';

  @override
  bool get isDisplayable => false;
}
