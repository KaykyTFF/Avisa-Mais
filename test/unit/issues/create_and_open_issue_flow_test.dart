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

  testWidgets(
    'adds up to 5 photos, adjusts and changes cover, creates issue, and navigates detail carousel',
    (WidgetTester tester) async {
      const tinyPng =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
      final photoRepo = InMemoryIssueRepository(
        seedDefaults: false,
        photoService: InMemoryIssuePhotoService(
          nextPickedDataUri: tinyPng,
          nextPickedDataUris: [tinyPng, tinyPng, tinyPng, tinyPng],
        ),
      );
      AppDependencies.initialize(
        AppDependencies.create(
          secureStorage: InMemorySecureStorageService(),
          issueRepository: photoRepo,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(home: _TestIssuesFlowHost()),
      );
      await tester.pumpAndSettle();

      // Pick 4 photos from gallery
      await tester.tap(find.byKey(const Key('add_issue_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escolher da galeria (até 5)'));
      await tester.pumpAndSettle();
      expect(find.text('Fotos (4/5)'), findsOneWidget);

      // Add 5th photo via camera -> opens editor dialog -> click Aplicar
      await tester.tap(find.byKey(const Key('add_more_issue_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tirar foto com a câmera'));
      await tester.pumpAndSettle();
      expect(find.text('Ajustar foto'), findsOneWidget);

      await tester.tap(find.byKey(const Key('apply_photo_adjustment_button')));
      await tester.pumpAndSettle();
      expect(find.text('Fotos (5/5)'), findsOneWidget);
      expect(find.byKey(const Key('add_more_issue_photo_button')), findsNothing);

      // Select 2nd thumbnail and promote it to cover
      await tester.tap(find.byKey(const Key('issue_photo_thumb_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('set_cover_issue_photo_button')));
      await tester.pumpAndSettle();
      expect(find.text('Capa'), findsOneWidget);

      // Open adjust editor on demand and apply
      await tester.tap(find.byKey(const Key('adjust_issue_photo_button')));
      await tester.pumpAndSettle();
      expect(find.text('Ajustar foto'), findsOneWidget);
      await tester.tap(find.byKey(const Key('apply_photo_adjustment_button')));
      await tester.pumpAndSettle();

      // Fill required fields and submit
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Digite o título...'),
        'Vazamento no corredor',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Digite a descrição...'),
        'Piso escorregadio em vários pontos.',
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

      // Open detail and verify multi-photo carousel (1/5 -> 2/5)
      await tester.tap(find.text('Vazamento no corredor'));
      await tester.pumpAndSettle();
      expect(find.text('1/5'), findsOneWidget);

      await tester.tap(find.byKey(const Key('issue_detail_next_photo')));
      await tester.pumpAndSettle();
      expect(find.text('2/5'), findsOneWidget);
    },
  );
}
