import 'package:a_plus/core/di/app_dependencies.dart';
import 'package:a_plus/data/repositories/issue_repository.dart';
import 'package:a_plus/data/services/issue_photo_service.dart';
import 'package:a_plus/data/services/secure_storage_service.dart';
import 'package:a_plus/features/issues/views/create_issue_screen.dart';
import 'package:a_plus/features/issues/views/issue_detail_screen.dart';
import 'package:a_plus/features/issues/widgets/feed/issues_feed_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestIssuesFlowHost extends StatefulWidget {
  const _TestIssuesFlowHost();

  @override
  State<_TestIssuesFlowHost> createState() => _TestIssuesFlowHostState();
}

class _TestIssuesFlowHostState extends State<_TestIssuesFlowHost> {
  final _searchController = TextEditingController();
  bool _creating = true;
  String? _openedIssueId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_openedIssueId != null) {
      return IssueDetailScreen(
        issueId: _openedIssueId!,
        isEmbedded: true,
        onBack: () => setState(() => _openedIssueId = null),
      );
    }
    if (_creating) {
      return CreateIssueScreen(
        isEmbedded: true,
        onIssueCreated: (_) => setState(() => _creating = false),
        onOpenIssue: (id) => setState(() {
          _creating = false;
          _openedIssueId = id;
        }),
      );
    }
    return Scaffold(
      body: IssuesFeedView(
        userName: 'Maria',
        viewModel: AppDependencies.instance.issueViewModel,
        searchController: _searchController,
        onOpenIssue: (id) => setState(() => _openedIssueId = id),
      ),
    );
  }
}

void main() {
  setUp(() {
    final issueRepo = InMemoryIssueRepository(
      seedDefaults: false,
      photoService: InMemoryIssuePhotoService(),
    );
    AppDependencies.initialize(
      AppDependencies.create(
        secureStorage: InMemorySecureStorageService(),
        issueRepository: issueRepo,
      ),
    );
  });

  tearDown(AppDependencies.resetForTesting);

  testWidgets(
    'creates an issue, displays it in the feed, and opens detail on card tap',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: _TestIssuesFlowHost()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Digite o título...'),
        'Projetor sem sinal na sala 08',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Digite a descrição...'),
        'Não reconhece o cabo HDMI.',
      );

      final sectorFinder = find.text('Selecione o setor');
      await tester.ensureVisible(sectorFinder);
      await tester.tap(sectorFinder);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Setor Informática'));
      await tester.pumpAndSettle();

      final confirmFinder = find.text('CONFIRMAR');
      await tester.ensureVisible(confirmFinder);
      await tester.tap(confirmFinder);
      await tester.pumpAndSettle();

      // Feed displays the newly created occurrence
      expect(find.text('Projetor sem sinal na sala 08'), findsOneWidget);

      // Tapping the card opens the occurrence detail screen
      await tester.tap(find.text('Projetor sem sinal na sala 08'));
      await tester.pumpAndSettle();

      expect(find.text('Ocorrência'), findsOneWidget);
      expect(find.text('Não reconhece o cabo HDMI.'), findsOneWidget);
    },
  );
}
