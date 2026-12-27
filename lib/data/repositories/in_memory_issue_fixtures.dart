import '../models/campus_model.dart';
import '../models/comment_model.dart';
import '../models/issue_history_model.dart';
import '../models/issue_model.dart';

/// Dados iniciais em memória para testes isolados e demonstração offline.
abstract final class InMemoryIssueFixtures {
  static const List<CampusModel> defaultCampuses =
      CampusModel.defaultIfpiCampuses;

  static const List<String> defaultSectorNames = [
    'Setor Administrativo',
    'Setor Informática',
    'Setor Eletrotécnica',
    'Setor Agropecuária',
    'Biblioteca',
    'Manutenção e Infraestrutura',
  ];

  static const List<IssueModel> defaultIssues = [
    IssueModel(
      id: '1',
      title: 'Datashow quebrado',
      location: 'Sala de Aula 10/Setor Informática',
      status: 'Resolvido',
      statusCode: 'RESOLVED',
      authorId: 'usr_01',
      authorName: 'Kayky Rocha',
      description: 'Não está conectando a nenhum notebook',
      upvotes: 17,
      downvotes: 0,
    ),
    IssueModel(
      id: '2',
      title: 'Ar condicionado danificado',
      location: 'Sala de Aula 13/Setor Administrativo',
      status: 'Pendente',
      statusCode: 'PENDING',
      authorId: 'usr_01',
      authorName: 'Kayky Rocha',
      description: 'Aparelho fazendo barulho alto e pingando água.',
      upvotes: 7,
      downvotes: 0,
    ),
    IssueModel(
      id: '3',
      title: 'Chão sujo',
      location: 'Sala de Aula 20/Setor Agropecuária',
      status: 'Pendente',
      statusCode: 'PENDING',
      authorId: 'usr_02',
      authorName: 'Lucas Santos',
      description: 'Resíduos de terra e poeira acumulados.',
      upvotes: 0,
      downvotes: 13,
    ),
    IssueModel(
      id: '4',
      title: 'Lâmpada piscando',
      location: 'Laboratório 3/Setor Eletrotécnica',
      status: 'Pendente',
      statusCode: 'PENDING',
      authorId: 'usr_03',
      authorName: 'Maria Silva',
      description: 'Lâmpada tubular piscando continuamente.',
      upvotes: 12,
      downvotes: 1,
    ),
    IssueModel(
      id: '5',
      title: 'Tomada sem energia',
      location: 'Biblioteca / Cabine 04',
      status: 'Resolvido',
      statusCode: 'RESOLVED',
      authorId: 'usr_04',
      authorName: 'Ana Paula',
      description: 'Tomada 110V não carrega os notebooks.',
      upvotes: 5,
      downvotes: 0,
    ),
  ];

  static Map<String, List<CommentModel>> buildDefaultComments() {
    final now = DateTime.now();
    return {
      '1': [
        CommentModel(
          id: 'c1',
          userName: 'Suporte TI IFPI',
          userRole: 'Equipe Técnica',
          content: 'Cabo HDMI substituído e projetor recalibrado com sucesso!',
          createdAt: now.subtract(const Duration(hours: 3)),
          isOfficial: true,
        ),
        CommentModel(
          id: 'c2',
          userName: 'Lucas Santos',
          userRole: 'Aluno - Informática',
          content: CommentModel.formatReplyContent(
            replyToName: 'Suporte TI IFPI',
            body: 'Testei agora há pouco e funcionou perfeitamente.',
          ),
          createdAt: now.subtract(const Duration(hours: 1)),
        ),
      ],
      '2': [
        CommentModel(
          id: 'c3',
          userName: 'Coordenação Administrativa',
          userRole: 'Gestão Predial',
          content: 'A equipe de manutenção virá amanhã pela manhã.',
          createdAt: now.subtract(const Duration(hours: 4)),
          isOfficial: true,
        ),
      ],
    };
  }

  static List<IssueStatusHistoryModel> buildDefaultHistoryFor(
    IssueModel issue,
  ) {
    final created = issue.createdAt ?? DateTime.now().toUtc();
    final entries = <IssueStatusHistoryModel>[
      IssueStatusHistoryModel(
        id: 'hist_${issue.id}_1',
        toStatus: 'PENDING',
        toStatusLabel: 'Pendente',
        changedById: issue.authorId ?? 'usr_01',
        changedByName: issue.authorName ?? 'Comunidade IFPI',
        note: 'Ocorrência criada.',
        createdAt: created,
      ),
    ];
    if (issue.status.toLowerCase().startsWith('resolv')) {
      entries.add(
        IssueStatusHistoryModel(
          id: 'hist_${issue.id}_2',
          fromStatus: 'PENDING',
          fromStatusLabel: 'Pendente',
          toStatus: 'RESOLVED',
          toStatusLabel: 'Resolvido',
          changedById: 'staff_01',
          changedByName: 'Equipe de Manutenção IFPI',
          note: 'Demanda concluída e verificada.',
          createdAt: created.add(const Duration(hours: 2)),
        ),
      );
    }
    return entries;
  }

  static IssueHistoryPageModel buildHistoryPage({
    required List<IssueModel> allIssues,
    String? currentUserId,
    String query = '',
    String? status,
    bool mineOnly = false,
    String sort = 'recent',
    int page = 1,
    int limit = 50,
  }) {
    bool matches(IssueModel item, String canonical) {
      final code = item.statusCode?.toUpperCase();
      if (code != null) return code == canonical;
      final lower = item.status.toLowerCase();
      return switch (canonical) {
        'RESOLVED' => lower.startsWith('resolv'),
        'IN_PROGRESS' => lower.contains('andamento'),
        'PENDING' => lower.startsWith('pend'),
        _ => false,
      };
    }

    final scoped = mineOnly
        ? allIssues.where((i) => i.userUpvoted || (currentUserId != null ? i.authorId == currentUserId : i.authorId != null)).toList()
        : List<IssueModel>.of(allIssues);
    final metrics = IssueHistoryMetricsModel(
      total: scoped.length,
      resolved: scoped.where((i) => matches(i, 'RESOLVED')).length,
      inProgress: scoped.where((i) => matches(i, 'IN_PROGRESS')).length,
      pending: scoped.where((i) => matches(i, 'PENDING')).length,
      totalUpvotes: scoped.fold<int>(0, (sum, i) => sum + i.upvotes),
    );
    final q = query.trim().toLowerCase();
    final filtered = scoped.where((item) {
      final okStatus = status == null || matches(item, status);
      final okQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.location.toLowerCase().contains(q) ||
          (item.description?.toLowerCase().contains(q) ?? false);
      return okStatus && okQuery;
    }).toList();
    if (sort == 'most_voted') {
      filtered.sort((a, b) => b.score.compareTo(a.score));
    } else {
      filtered.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    }
    return IssueHistoryPageModel(
      metrics: metrics,
      items: List.unmodifiable(filtered),
      page: page,
      limit: limit,
      total: filtered.length,
      totalPages: 1,
    );
  }
}
