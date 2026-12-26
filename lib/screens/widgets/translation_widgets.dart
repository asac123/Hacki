import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hacki/services/translation_service.dart';

/// Shows a small translate affordance next to a piece of text, and the
/// Chinese translation below the original once it is available.
///
/// The original text is always kept on screen; the translation is shown
/// underneath it. When translation fails, nothing is shown except a
/// retry affordance, and the original text stays as it is.
class TranslatableText extends StatefulWidget {
  const TranslatableText({
    required this.text,
    required this.autoTranslate,
    super.key,
    this.isHtml = false,
    this.translatedStyle,
    this.isBlock = false,
  });

  /// The source text to translate. Plain text, unless [isHtml] is true.
  final String text;

  /// Whether the source [text] is HTML (comment bodies are).
  final bool isHtml;

  /// Whether to fetch the translation automatically when built.
  final bool autoTranslate;

  /// Style for the translated text. Defaults to the ambient default style.
  final TextStyle? translatedStyle;

  /// Whether to render the translation inside a subtle container.
  final bool isBlock;

  @override
  State<TranslatableText> createState() => _TranslatableTextState();
}

class _TranslatableTextState extends State<TranslatableText> {
  String? _translated;
  bool _translating = false;
  bool _failed = false;
  bool _showTranslation = false;

  /// Monotonically increasing id for each translation request, used to
  /// discard results that belong to a stale source text.
  int _requestId = 0;

  /// Set when the text changed while a translation was in flight; the
  /// in-flight request triggers a fresh translation for the new text
  /// once it finishes.
  bool _pendingTranslate = false;

  String get _sourceText {
    final String text = widget.isHtml
        ? TranslationService.plainTextFromHtml(widget.text)
        : widget.text.trim();
    return text;
  }

  @override
  void initState() {
    super.initState();
    if (widget.autoTranslate) {
      unawaited(_translate());
    }
  }

  @override
  void didUpdateWidget(TranslatableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) {
      _translated = null;
      _failed = false;
      _showTranslation = false;
      if (widget.autoTranslate) {
        if (_translating) {
          // A translation for the old text is still in flight. Let it
          // finish, then translate the new text instead of letting the
          // old result overwrite it.
          _pendingTranslate = true;
        } else {
          unawaited(_translate());
        }
      }
    } else if (widget.autoTranslate && !oldWidget.autoTranslate) {
      unawaited(_translate());
    }
  }

  Future<void> _translate() async {
    final String source = _sourceText;
    if (!TranslationService.needsTranslation(source)) {
      return;
    }
    if (_translating) {
      return;
    }
    final int requestId = ++_requestId;
    setState(() {
      _translating = true;
      _failed = false;
    });
    final String? result = await TranslationService.translate(source);
    if (!mounted) {
      return;
    }
    if (requestId != _requestId || _sourceText != source) {
      // The text changed while this request was in flight, so this
      // result belongs to the old text. Drop it instead of showing a
      // translation that does not match the text on screen.
      final bool shouldRetry = _pendingTranslate;
      _pendingTranslate = false;
      setState(() {
        _translating = false;
      });
      if (shouldRetry) {
        unawaited(_translate());
      }
      return;
    }
    setState(() {
      _translating = false;
      if (result == null) {
        _failed = true;
        _translated = null;
        _showTranslation = false;
      } else if (result == source) {
        _failed = false;
        _translated = null;
        _showTranslation = false;
      } else {
        _translated = result;
        _showTranslation = true;
      }
    });
  }

  void _toggleTranslation() {
    if (_translated != null) {
      setState(() {
        _showTranslation = !_showTranslation;
      });
    } else {
      unawaited(_translate());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!TranslationService.needsTranslation(_sourceText)) {
      return const SizedBox.shrink();
    }
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextStyle translatedStyle =
        widget.translatedStyle ?? DefaultTextStyle.of(context).style;
    final bool showBlock =
        widget.isBlock && _showTranslation && _translated != null;
    // 卡片内的译文颜色必须取自与卡片背景同一色系的 onSurface。
    // 之前译文用 ambient 样式、卡片背景用 surfaceContainerLow，两者色系不一致时
    // （深色模式下浅色字落在浅色卡片上）文字几乎看不见。
    final TextStyle blockTranslatedStyle =
        translatedStyle.copyWith(color: colorScheme.onSurface);
    final Widget translation = _showTranslation && _translated != null
        ? Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _translated!,
              style: showBlock ? blockTranslatedStyle : translatedStyle,
            ),
          )
        : const SizedBox.shrink();
    final Widget toggle = InkWell(
      onTap: _translating ? null : _toggleTranslation,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.translate,
              size: 13,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Text(
              _translating
                  ? '翻译中…'
                  : _failed
                  ? '翻译失败，点按重试'
                  : _translated != null
                  ? (_showTranslation ? '收起译文' : '查看译文')
                  : '翻译',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[translation, toggle],
    );
    if (showBlock) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(8),
        ),
        child: content,
      );
    }
    return content;
  }
}
