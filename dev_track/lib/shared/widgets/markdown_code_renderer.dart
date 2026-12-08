import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:flutter_highlight/themes/atom-one-light.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';

class MarkdownCodeRenderer extends StatelessWidget {
  const MarkdownCodeRenderer({
    super.key,
    required this.content,
    this.defaultCodeLanguage,
    this.forceCodeSnippet = false,
  });

  final String content;
  final String? defaultCodeLanguage;
  final bool forceCodeSnippet;

  @override
  Widget build(BuildContext context) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      return Text(
        'Nothing to preview yet.',
        style: context.textTheme.bodyMedium?.copyWith(
          color: context.colors.textMuted,
        ),
      );
    }

    if (forceCodeSnippet && !trimmed.contains('```')) {
      return SyntaxCodeBlock(
        code: content,
        language: defaultCodeLanguage ?? 'dart',
      );
    }

    final segments = _parseSegments(content);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < segments.length; i++) ...[
          if (segments[i].isCode)
            SyntaxCodeBlock(
              code: segments[i].text,
              language: segments[i].language ?? defaultCodeLanguage ?? 'dart',
            )
          else
            _MarkdownProseBlock(markdown: segments[i].text),
          if (i < segments.length - 1)
            const SizedBox(height: AppConstants.spaceSm),
        ],
      ],
    );
  }

  List<_ContentSegment> _parseSegments(String source) {
    final regex = RegExp(r'```([a-zA-Z0-9_+-]*)\n([\s\S]*?)```');
    final matches = regex.allMatches(source).toList();
    if (matches.isEmpty) {
      return [_ContentSegment(isCode: false, text: source)];
    }

    final segments = <_ContentSegment>[];
    int currentIndex = 0;

    for (final match in matches) {
      if (match.start > currentIndex) {
        final prose = source.substring(currentIndex, match.start).trim();
        if (prose.isNotEmpty) {
          segments.add(_ContentSegment(isCode: false, text: prose));
        }
      }

      final lang = match.group(1)?.trim();
      final code = (match.group(2) ?? '').trimRight();
      segments.add(
        _ContentSegment(
          isCode: true,
          text: code,
          language: (lang != null && lang.isNotEmpty) ? lang : null,
        ),
      );
      currentIndex = match.end;
    }

    if (currentIndex < source.length) {
      final trailing = source.substring(currentIndex).trim();
      if (trailing.isNotEmpty) {
        segments.add(_ContentSegment(isCode: false, text: trailing));
      }
    }

    return segments;
  }
}

class _ContentSegment {
  const _ContentSegment({
    required this.isCode,
    required this.text,
    this.language,
  });

  final bool isCode;
  final String text;
  final String? language;
}

class _MarkdownProseBlock extends StatelessWidget {
  const _MarkdownProseBlock({required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = context.textTheme;

    return MarkdownBody(
      data: markdown,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: textTheme.bodyLarge,
        h1: textTheme.headlineMedium,
        h2: textTheme.headlineSmall,
        h3: textTheme.titleLarge,
        listBullet: textTheme.bodyLarge,
        blockquoteDecoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          border: Border(
            left: BorderSide(color: colors.accent, width: 3),
          ),
        ),
        blockquotePadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        code: AppTextStyles.codeStyle(
          color: colors.accent,
          fontSize: 12.5,
        ),
        codeblockDecoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(color: colors.border, width: 1),
        ),
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: colors.border, width: 1),
          ),
        ),
      ),
    );
  }
}

class SyntaxCodeBlock extends StatelessWidget {
  const SyntaxCodeBlock({
    super.key,
    required this.code,
    this.language = 'dart',
  });

  final String code;
  final String language;

  String _normalizeLanguage(String raw) {
    final lower = raw.trim().toLowerCase();
    return switch (lower) {
      'js' => 'javascript',
      'ts' => 'typescript',
      'py' => 'python',
      'sh' || 'zsh' || 'shell' => 'bash',
      'kt' => 'kotlin',
      'yml' => 'yaml',
      '' => 'dart',
      _ => lower,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final normalizedLang = _normalizeLanguage(language);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1117) : const Color(0xFFF6F8FA),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: colors.borderStrong, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              border: Border(
                bottom: BorderSide(color: colors.border, width: 1),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.code_rounded, size: 14, color: colors.accent),
                const SizedBox(width: 6),
                Text(
                  normalizedLang.toUpperCase(),
                  style: AppTextStyles.codeStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Code snippet copied to clipboard.'),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 13,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Copy',
                          style: context.textTheme.labelSmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: HighlightView(
              code,
              language: normalizedLang,
              theme: isDark ? atomOneDarkTheme : atomOneLightTheme,
              padding: const EdgeInsets.all(12),
              textStyle: AppTextStyles.codeStyle(
                color: colors.textPrimary,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
