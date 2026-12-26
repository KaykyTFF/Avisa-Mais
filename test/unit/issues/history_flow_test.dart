import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/core/errors/app_exception.dart';
import 'package:a_plus/data/models/issue_history_model.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/issues/viewmodels/history_viewmodel.dart';
import 'package:a_plus/features/issues/views/history_screen.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/features/issues/widgets/history/history_filters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _AuthRequiredHistoryRepo extends InMemoryIssueRepository {
  @override
  Future<IssueHistoryPageModel> fetchIssuesHistory({
    String query = '',
    String? status,
    bool mineOnly = false,
    String sort = 'recent',
    int page = 1,
    int limit = 50,
  }) async {
    if (mineOnly) throw AppException.unauthorized();
    return super.fetchIssuesHistory(
      query: query,
      status: status,
      mineOnly: mineOnly,
      sort: sort,
      page: page,
      limit: limit,
    );
  }
}

class _HistoryToDetailHost extends StatefulWidget {
  const _HistoryToDetailHost();

  @override
  State<_HistoryToDetailHost> createState() => _HistoryToDetailHostState();
}

class _HistoryToDetailHostState extends State<_HistoryToDetailHost> {
  String? _openedId;

  @override
  Widget build(BuildContext context) {
    if (_openedId != null) {
      return IssueDetailScreen(
        issueId: _openedId!,
        isEmbedded: true,
        onBack: () => setState(() => _openedId = null),
      );
    }
    return HistoryScreen(
      isEmbedded: true,
      onOpenIssue: (id) => setState(() => _openedId = id),
    );
  }
}

void main() {
  group('HistoryViewModel', () {
    test('loads metrics, filters by status, and sorts by mostVoted', () async {
      final repo = InMemoryIssueRepository(seedDefaults: true);
      final vm = HistoryViewModel(repository: repo);

      await vm.loadHistory();
      expect(vm.metrics.total, equals(5));
      expect(vm.metrics.resolved, equals(2));
      expect(vm.metrics.pending, equals(3));

      await vm.setFilter(HistoryFilter.resolved);
      expect(vm.items.every((i) => i.status == 'Resolvido'), isTrue);

      await vm.setFilter(HistoryFilter.all);
      await vm.setSort(HistorySort.mostVoted);
      expect(vm.items.first.upvotes, greaterThanOrEqualTo(vm.items.last.upvotes));

      await vm.setSort(HistorySort.mostDownvoted);
      expect(vm.items.first.downvotes, greaterThanOrEqualTo(vm.items.last.downvotes));

      await vm.setSort(HistorySort.oldest);
      expect(vm.items.length, equals(5));
      vm.dispose();
    });

    test('flags requiresLoginForFilter when mineOnly returns 401', () async {
      final vm = HistoryViewModel(repository: _AuthRequiredHistoryRepo());
      await vm.setFilter(HistoryFilter.myIssues);

      expect(vm.requiresLoginForFilter, isTrue);
      expect(vm.items, isEmpty);
      vm.dispose();
    });
  });

  group('HistoryScreen -> IssueDetailScreen timeline flow', () {
    setUp(() {
      AppDependencies.initialize(
        AppDependencies.create(
          secureStorage: InMemorySecureStorageService(),
          issueRepository: InMemoryIssueRepository(seedDefaults: true),
          useRemoteApi: false,
        ),
      );
    });

    tearDown(AppDependencies.resetForTesting);

    testWidgets(
      'filters resolved issues, opens detail, and displays status timeline',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 932));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(home: _HistoryToDetailHost()),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('history_hero_header')), findsOneWidget);
        expect(find.textContaining('Bem-vindo de volta'), findsNothing);
        expect(find.text('Histórico de Demandas'), findsOneWidget);
        expect(find.text('Apoios'), findsNothing);
        expect(find.text('Minhas Atividades'), findsNothing);
        expect(find.text('Em andamento'), findsNothing);
        expect(find.text('Datashow quebrado'), findsOneWidget);

        // Abre menu de ordenação e valida as 4 opções
        await tester.tap(find.byKey(const Key('history_sort_button')));
        await tester.pumpAndSettle();
        expect(find.text('Mais recentes'), findsOneWidget);
        expect(find.text('Mais antigos'), findsOneWidget);
        expect(find.text('Mais votados bem'), findsOneWidget);
        expect(find.text('Mais votados mal'), findsOneWidget);
        await tester.tap(find.text('Mais votados mal'));
        await tester.pumpAndSettle();

        final resolvedChip = find.text('Resolvidas');
        await tester.ensureVisible(resolvedChip);
        await tester.tap(resolvedChip);
        await tester.pumpAndSettle();

        expect(find.text('Datashow quebrado'), findsOneWidget);
        expect(find.text('Ar condicionado danificado'), findsNothing);

        await tester.tap(find.text('Datashow quebrado'));
        await tester.pumpAndSettle();

        expect(find.text('Histórico de Status'), findsOneWidget);
        expect(find.text('Pendente → Resolvido'), findsOneWidget);
      },
    );
  });
}
