import 'dart:io';

import 'package:a_plus/core/theme/app_colors.dart';
import 'package:a_plus/core/theme/app_theme.dart';
import 'package:a_plus/data/models/issue_model.dart';
import 'package:a_plus/features/issues/widgets/detail/issue_detail_vote_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppColors & AppTheme yellow palette consistency', () {
    test('uses login screen yellow (#ECC013) as the primary base token', () {
      expect(AppColors.primaryYellow, equals(const Color(0xFFECC013)));
      expect(AppColors.inputBorderFocus, equals(AppColors.primaryYellow));
      expect(AppTheme.light.colorScheme.primary, equals(AppColors.primaryYellow));
      expect(
        AppTheme.light.colorScheme.primaryContainer,
        equals(AppColors.primaryYellowSoft),
      );
    });

    test('forbids legacy or hardcoded brand yellow hexes outside app_colors.dart', () {
      final legacyYellowPattern = RegExp(
        r'0xFF(D4A300|B88600|8B6B00|E5A700|F4C430|F3C724|ECC013)',
        caseSensitive: false,
      );
      final violations = <String>[];

      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final normalized = entity.path.replaceAll('\\', '/');
        if (normalized.endsWith('lib/core/theme/app_colors.dart')) continue;
        final content = entity.readAsStringSync();
        if (legacyYellowPattern.hasMatch(content)) {
          violations.add(normalized);
        }
      }

      expect(
        violations,
        isEmpty,
        reason: 'Use AppColors tokens instead of hardcoded yellow hexes: $violations',
      );
    });

    testWidgets('IssueDetailVoteBar uses semantic green/red AppColors tokens', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssueDetailVoteBar(
              issue: const IssueModel(
                id: '1',
                title: 'Datashow quebrado',
                location: 'Sala 10',
                status: 'Resolvido',
                upvotes: 16,
                downvotes: 0,
                userUpvoted: true,
              ),
              commentsCount: 2,
              onUpvote: () {},
              onDownvote: () {},
            ),
          ),
        ),
      );

      final upIcon = tester.widget<Icon>(find.byIcon(Icons.arrow_upward_rounded));
      expect(upIcon.color, equals(AppColors.voteUp));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssueDetailVoteBar(
              issue: const IssueModel(
                id: '1',
                title: 'Datashow quebrado',
                location: 'Sala 10',
                status: 'Pendente',
                upvotes: 10,
                downvotes: 2,
                userDownvoted: true,
              ),
              commentsCount: 2,
              onUpvote: () {},
              onDownvote: () {},
            ),
          ),
        ),
      );

      final downIcon = tester.widget<Icon>(find.byIcon(Icons.arrow_downward_rounded));
      expect(downIcon.color, equals(AppColors.voteDown));
    });
  });
}
