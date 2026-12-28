# AGENTS.md — Constituição Técnica do App Flutter (`Avisa Mais` / `A+`)

---

## 1. Escopo e Regras Fundamentais

> **ESCOPO ESTRITO:** Este arquivo aplica-se **EXCLUSIVAMENTE** ao aplicativo frontend Flutter (`A+`).  
> Ele **não** se aplica ao repositório da API backend (`../avisa-mais-api`).  
> Nunca acesse, modifique ou crie arquivos no backend a partir de tarefas deste repositório e nunca duplique regras de segurança/autorização do servidor no cliente.

> **REGRA ZERO (INEGOCIÁVEL):** Nunca contorne travas de qualidade (`// ignore:`, `// ignore_for_file:`, remoção de testes, `dynamic` sem justificativa ou flexibilização dos limites objetivos de linhas) para "fazer passar". Sempre corrija a causa raiz ou extraia componentes/classes menores.

### Convenção de Status neste Documento
> **Conclusão arquitetural não significa conclusão funcional.** Toda regra neste documento deve ser interpretada segundo a classificação abaixo:

- **Arquitetura implementada:** estrutura **Feature-First + MVVM** (`lib/features/`, `lib/core/`, `lib/data/`, `lib/routes/`, `lib/widgets/`), Composition Root (`AppDependencies`), `ViewState<T>`, `SafeChangeNotifier`, `AppException`/`ErrorMessageMapper`/`ErrorFeedback`, `AppLogger`, `AppEnv` e `AppRouter`.
- **Guardrails implementados e testados:** regras estáticas em `analysis_options.yaml` e verificações arquiteturais em `test/architecture/guardrails_test.dart` (limites universais de 300/250 linhas, isolamento entre features, proibição de `lib/screens/` e `lib/viewmodels/`, DI explícita, armazenamento seguro e logging).
- **Funcionalidades implementadas e integradas via HTTP à `avisa-mais-api`:** autenticação e sessão (`/api/v1/auth/*` com OTP de 6 dígitos, rotação automática de refresh token em `ApiClientService` e armazenamento seguro via `SecureStorageService`), perfil e senha (`/api/v1/users/me` + `/api/v1/campuses`), ocorrências completas (`/api/v1/issues` — feed, criação com catálogo dinâmico, detalhes, edição, soft delete e histórico agregado `/api/v1/issues/history` + linha do tempo), alteração de status RBAC (`PATCH /api/v1/issues/{id}/status` com reabertura justificada para `STAFF`/`ADMIN`), votação idempotente otimista com rollback (`PUT`/`DELETE /api/v1/issues/{id}/vote`), chat real de comentários (`GET`/`POST`/`DELETE /api/v1/issues/{id}/comments` com atualização periódica) e upload multipart real no MinIO/S3 (`POST /api/v1/uploads/issues` e `/api/v1/uploads/avatars`).
- **Recursos pendentes:** paginação sob demanda/scroll infinito na UI e notificações push reais.

---

## 2. Arquitetura Modular, Organização de Pastas e Nomenclatura

O app adota efetivamente **Feature-First + MVVM** com camadas bem definidas (**UI -> ViewModel -> Repository -> Service**) e **organização modular por tela**, garantindo baixo acoplamento, reutilização consciente, testabilidade e manutenção simples.

As antigas pastas `lib/screens/` e `lib/viewmodels/` foram eliminadas e sua recriação é bloqueada automaticamente por `test/architecture/guardrails_test.dart`.

### Estrutura Real do Projeto (`lib/`)
```text
lib/
├── main.dart                       # Bootstrap (binding, AppEnv.validate, AppDependencies.initialize, orientação, runApp)
├── core/                           # Infraestrutura global (ZERO lógica de feature)
│   ├── config/
│   │   └── app_env.dart            # Ambientes (development/staging/production) via --dart-define + validação
│   ├── di/
│   │   └── app_dependencies.dart   # Composition Root centralizado (sem framework de DI extra)
│   ├── errors/
│   │   ├── app_exception.dart      # Contrato de erro alinhado ao ApiErrorResponse da API
│   │   ├── error_message_mapper.dart # Tradução segura para mensagens amigáveis na UI
│   │   └── error_feedback.dart     # Exibição padronizada de erros (SnackBar)
│   ├── logging/
│   │   └── app_logger.dart         # Logging centralizado (dart:developer) com redação de segredos
│   ├── network/
│   │   └── api_endpoints.dart      # Rotas /api/v1/... centralizadas (zero URL mágica)
│   ├── state/
│   │   ├── view_state.dart         # Estados padronizados (initial, loading, success, error)
│   │   └── safe_change_notifier.dart # Proteção contra notifyListeners() após dispose()
│   └── theme/                      # Localização central e única do Design System
│       ├── app_colors.dart         # Paleta oficial de cores
│       ├── app_spacing.dart        # Tokens de espaçamento e raios de borda
│       ├── app_typography.dart     # Tokens tipográficos
│       └── app_theme.dart          # ThemeData Material 3 centralizado
├── data/                           # Camada de dados compartilhada e entidades de domínio/API
│   ├── models/                     # Modelos imutáveis únicos (*_model.dart) com fromJson / toJson / copyWith
│   ├── repositories/               # Interfaces + implementações HTTP reais (e InMemory para testes/offline)
│   └── services/                   # SecureStorageService, ApiClientService (JSON + multipart), MediaUploadService, UserRemoteService e PhotoServices
├── features/                       # Módulos organizados por funcionalidade (Feature-First MVVM)
│   ├── auth/                       # views/, viewmodels/, widgets/ (auth_scaffold, otp_code_input, social_auth_buttons + login/, register/)
│   ├── issues/                     # views/, viewmodels/, widgets/ (issue_card + feed/, create/, history/, detail/)
│   ├── profile/                    # views/ e widgets/profile/
│   └── settings/                   # views/ e widgets/settings/
├── routes/                         # AppRoutes + AppRouter + HomeScreen (shell de abas)
└── widgets/                        # Componentes visuais verdadeiramente globais (AppHeaderBar, AppBottomNavBar, AppPrimaryButton, etc.)
```

### Organização Modular por Feature e por Tela (Padrão Oficial)
Cada funcionalidade vive em `lib/features/<nome_da_feature>/`, agrupando suas telas em `views/`, seus estados em `viewmodels/` e seus componentes auxiliares em `widgets/` — **com subpastas por tela para componentes exclusivos daquela tela**:

```text
lib/
└── features/
    └── issues/
        ├── views/
        │   ├── create_issue_screen.dart
        │   ├── history_screen.dart
        │   └── issue_detail_screen.dart
        ├── viewmodels/
        │   ├── issue_viewmodel.dart
        │   ├── issue_catalog_loader.dart
        │   ├── issue_vote_sync.dart
        │   ├── history_viewmodel.dart
        │   ├── issue_chat_viewmodel.dart
        │   └── issue_status_viewmodel.dart
        └── widgets/
            ├── issue_card.dart              # Compartilhado dentro da feature `issues`
            ├── issue_image_view.dart        # Compartilhado dentro da feature `issues`
            ├── feed/                        # Exclusivos do feed principal
            │   └── issues_feed_view.dart
            ├── detail/                      # Exclusivos da tela de detalhes
            │   ├── issue_detail_header.dart
            │   ├── issue_detail_vote_bar.dart
            │   ├── issue_status_timeline.dart
            │   ├── issue_comments_section.dart
            │   ├── issue_chat_bubble.dart
            │   ├── edit_issue_dialog.dart
            │   └── change_status_dialog.dart
            ├── history/                     # Exclusivos da tela de histórico
            │   ├── history_metrics_row.dart
            │   ├── history_filters.dart
            │   ├── history_issue_card.dart
            │   └── history_empty_state.dart
            └── create/                      # Exclusivos da tela de criação
                ├── issue_photo_picker.dart
                └── issue_sector_picker.dart
```

> **Diretriz de criação (não crie pastas vazias):** crie subpastas dentro de `lib/features/<feature>/` apenas conforme a necessidade real da funcionalidade.

#### Regras de Organização por Tela
1. **`views/` contém apenas as telas completas:** cada tela tem seu próprio arquivo em `views/`. A pasta `widgets/` contém apenas componentes auxiliares — nunca cópias de telas.
2. **Isolamento de componentes por tela:** widgets exclusivos de uma tela ficam em uma subpasta com o contexto daquela tela dentro de `widgets/` (ex.: `widgets/detail/`, `widgets/create/`, `widgets/history/`).
3. **Compartilhamento dentro da feature:** componentes usados por mais de uma tela da mesma funcionalidade ficam diretamente em `features/<feature>/widgets/` (ou subpasta `shared/` se o volume justificar).
4. **Sem mistura nem duplicação:** não misture na mesma pasta componentes sem relação apenas por pertencerem à mesma feature e nunca duplique um componente para evitar um `import`.
5. **Decisão arquitetural sobre `models/`, `repositories/` e `data/` (Sem Duplicidade de Camadas):**
   - **Entidades compartilhadas e modelos de domínio/API (`*_model.dart`):** permanecem centralizados em `lib/data/models/` (`IssueModel`, `UserModel`, `CommentModel`, `AuthTokensModel`), preservando a regra de modelo único verificada por `guardrails_test.dart`. Não reorganize ou mova os modelos existentes sem necessidade real.
   - **Modelos exclusivamente de apresentação:** tipos auxiliares restritos à camada visual de uma feature (ex.: filtros, ordenações como `HistoryFilter`/`HistorySort`, ou futuros view-data/UI states sem papel de entidade de domínio/API) podem viver dentro da própria feature (`lib/features/<feature>/`) quando houver justificativa clara, sem nunca duplicar entidades de `lib/data/models/`.
   - **Repositórios e serviços compartilhados:** permanecem centralizados em `lib/data/` (`repositories/`, `services/`) e compostos em `lib/core/di/app_dependencies.dart`, evitando criar uma segunda camada paralela de acesso a dados.

### Critérios Objetivos para Compartilhamento de Componentes

| Situação | Localização Obrigatória |
|---|---|
| Utilizado exclusivamente por uma única tela | `lib/features/<feature>/widgets/<tela>/` |
| Utilizado por várias telas da mesma funcionalidade | `lib/features/<feature>/widgets/` |
| Utilizado por funcionalidades independentes diferentes | `lib/widgets/` |
| Relacionado a tema, tokens visuais ou infraestrutura global | `lib/core/` |

- **Exemplo prático:** `issue_card.dart` pertence a `lib/features/issues/widgets/` e `auth_scaffold.dart` / `otp_code_input.dart` / `social_auth_buttons.dart` pertencem a `lib/features/auth/widgets/` — não à pasta global `lib/widgets/`.
- **Promoção consciente:** só mova um componente para `lib/widgets/` quando houver reutilização real entre **duas ou mais funcionalidades independentes**.

### Leis de Isolamento, Modularidade e Injeção de Dependências
1. **View / Screen burra (apenas UI):** renderiza estado vindo do `ViewModel` e dispara intenções do usuário. **Proibido** colocar regras de negócio em widgets ou chamar HTTP, `dart:io`, `package:http`, `dio` ou `data/services/` diretamente em telas/widgets.
2. **Baixo acoplamento entre features (Implementado e verificado em `guardrails_test.dart`):** uma feature (`lib/features/<A>/`) **nunca** deve importar arquivos internos de outra feature (`lib/features/<B>/`) nem criar dependências circulares. Compartilhamento entre features ocorre via `lib/data/`, `lib/core/`, `lib/routes/` ou `lib/widgets/`.
3. **Injeção explícita de dependências (Implementado):**
   - Todo `ViewModel` recebe seus `Repositories` explicitamente pelo construtor (`required`).
   - **Proibido** instanciar repositórios concretos dentro de ViewModels ou manter singletons ocultos (`static final _instance`) em ViewModels.
   - A composição é centralizada em `lib/core/di/app_dependencies.dart` (`AppDependencies`), preservando substituição fácil por mocks/fakes em testes.
   - Não introduza frameworks externos de DI sem necessidade real comprovada.
4. **ViewModel sem dependência de UI:** estende `SafeChangeNotifier`, expõe `ViewState<T>` e **nunca** guarda `BuildContext` ou exibe `SnackBar`/`Dialog`.
5. **Repository atrás de interface:** define contrato abstrato (`AuthRepository`, `IssueRepository`), traduz respostas/falhas de `Services` para modelos de `lib/data/models/` e `AppException`.
6. **Modelo único e tema centralizado:** entidades de domínio/API vivem exclusivamente em `lib/data/models/` e toda infraestrutura de tema vive exclusivamente em `lib/core/theme/` (proibido recriar `lib/theme/` ou `lib/models/`).

### Convenções de Nomenclatura, Imports e Documentação
- **Arquivos e pastas:** `snake_case` descritivo refletindo o papel (`issue_detail_screen.dart`, `issue_detail_header.dart`, `secure_storage_service.dart`, `auth_viewmodel.dart`).
- **Classes, enums e typedefs:** `UpperCamelCase` refletindo o papel (`AuthViewModel`, `IssueRepository`, `AppException`, `IssueCard`).
- **Métodos, variáveis e parâmetros:** `lowerCamelCase`; membros privados com prefixo `_`; constantes descritivas sem abreviações obscuras.
- **Organização de imports:** agrupe em 3 blocos separados por linha em branco: (1) `dart:*`, (2) `package:*`, (3) imports relativos do projeto.
- **Sem dependências circulares e sem código duplicado:** `core/` nunca depende de `features/` ou `routes/` (exceto o Composition Root em `core/di/app_dependencies.dart` que compõe os ViewModels); extraia lógica ou widgets repetidos respeitando a tabela de compartilhamento acima.
- **Documentação técnica:** atualize `AGENTS.md` e `README.md` quando houver mudanças arquiteturais relevantes e registre decisões técnicas de impacto. Evite comentários redundantes que apenas repetem o óbvio; documente *porquês*, contratos e restrições.

---

## 3. Limites Objetivos de Código e Qualidade

Todo código em `lib/` é verificado universalmente (sem exceções) por `analysis_options.yaml` e `test/architecture/guardrails_test.dart`:

| Regra | Limite / Status |
|---|---|
| Linhas efetivas por arquivo de UI em `lib/` (`views/`, `widgets/`, `routes/home_screen.dart`) | **Máx. 300 linhas** (universal, sem exceções) |
| Linhas efetivas por arquivo de lógica (`core/`, `data/`, `features/*/viewmodels/`, `routes/` exceto shell) | **Máx. 250 linhas** (universal, sem exceções) |
| Recriação das pastas removidas `lib/screens/` e `lib/viewmodels/` | **Proibida** (`guardrails_test.dart`; usar `lib/features/`) |
| Uso de `print()` ou `debugPrint()` direto em `lib/` | **Proibido** (`avoid_print` + `guardrails_test.dart`; use `AppLogger`) |
| `// ignore:` em regras críticas de análise | **Proibido** |
| Singletons ocultos (`_instance`) em ViewModels | **Proibido** |
| Credenciais sensíveis em `SharedPreferences` | **Proibido** |
| URL `http://` ou `https://` hardcoded em telas/widgets | **Proibido** (use `AppEnv` + `ApiEndpoints`) |
| Telas/widgets importando `data/services/`, `dart:io`, `http` ou `dio` | **Proibido** |
| Importação direta entre features distintas (`features/<A>` -> `features/<B>`) | **Proibido** (`guardrails_test.dart`) |
| Modelos duplicados fora de `lib/data/models/` | **Proibido** |
| Pasta duplicada `lib/theme/` | **Proibida** (use `lib/core/theme/`) |
| Tipos implícitos perigosos | `strict-casts` e `strict-raw-types` ativos |

### Definição Objetiva de Linha Efetiva (idêntica ao `guardrails_test.dart`)
Considera-se **linha efetiva** toda linha que, após `trim()`, **não** esteja vazia e **não** inicie com `//`, `/*`, `*` ou `*/`. Imports, declarações, código e chaves de fechamento **são contabilizados**.  
> Não divida arquivos artificialmente apenas para cumprir o limite: priorize coesão real, legibilidade e extração de widgets/classes com responsabilidade única.

---

## 4. UI, Design System, Responsividade e Acessibilidade

### Design System e Critérios de Componentização Consciente
- Centralize tokens visuais exclusivamente em `lib/core/theme/` (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppTheme`) e componentes globais em `lib/widgets/`.
- Evite repetir `Color(0xFF...)` ou estilos inline quando já existir token em `AppColors` / `AppTypography` *(padronização contínua dos estilos inline ainda presentes em algumas telas)*.
- **Quando extrair um componente (sem exageros):** extraia um **`StatelessWidget` dedicado** (preferencialmente `const`) quando o trecho:
  - possui responsabilidade visual ou comportamental própria (ex.: card, cabeçalho, filtro, bottom sheet, formulário);
  - tem complexidade suficiente para prejudicar a legibilidade do `build()` (ex.: acima de ~60–80 linhas);
  - é reutilizado ou possui potencial real de reutilização;
  - pode ser testado ou mantido de maneira independente;
  - melhora efetivamente a clareza e a organização do módulo.
- **Quando NÃO extrair:** não transforme trechos triviais de interface em arquivos separados nem crie abstrações artificiais apenas para reduzir linhas. Os limites universais de 300/250 linhas continuam obrigatórios e devem ser atendidos por coesão real.

### Responsividade e Adaptação de Interfaces
*(Obrigatório em toda nova tela e nas evoluções das telas existentes)*
- Projete layouts funcionais tanto para smartphones compactos (ex.: 320–360dp de largura) quanto para telas grandes (ex.: >= 412dp / tablets), preservando a identidade visual.
- Adapte componentes ao espaço disponível com `LayoutBuilder`, `Expanded`, `Flexible`, `ConstrainedBox` (ex.: `maxWidth` em formulários) e `Wrap` quando necessário.
- **Prevenção de overflow horizontal e vertical:** nunca confie em larguras/alturas fixas rígidas para textos dinâmicos; use `Expanded`/`Flexible` em `Row`, `softWrap: true` e `TextOverflow.ellipsis` quando apropriado.
- **Teclado virtual e rolagem:** toda tela com campos de texto ou conteúdo extenso deve usar `SingleChildScrollView` (ou `ListView`) com `SafeArea` e tratamento adequado de `viewInsets`, impedindo sobreposição ou `RenderFlex overflow` quando o teclado abrir.
- **Textos dinâmicos e fontes ampliadas:** evite containers de altura fixa contendo textos que possam quebrar em mais linhas com `textScaler` elevado; use `minHeight` (`ConstrainedBox`) em vez de `height` rígida sempre que possível.
- **Dimensões fixas conscientes:** restrinja tamanhos fixos a ícones, avatares, espaçadores e alvos mínimos de toque.

### Acessibilidade
*(Parcialmente adotado em `tooltip` de `IconButton`s principais; `Semantics`/`ExcludeSemantics`, auditoria sistemática de contraste e testes com ampliação de fonte seguem como **Requisito arquitetural futuro** obrigatório para novas telas e refatorações)*
- Utilize `Semantics` (e `ExcludeSemantics` em elementos puramente decorativos) para manter uma hierarquia semântica clara para leitores de tela (TalkBack / VoiceOver).
- Todo `IconButton`, botão apenas com ícone e imagem informativa deve possuir `tooltip` ou `semanticLabel` descritivo.
- Garanta contraste adequado entre texto/ícone e fundo (padrão WCAG AA) ao escolher combinações de cores do Design System.
- **Nunca dependa exclusivamente de cor** para transmitir estado ou alerta: combine cor com rótulo textual e/ou ícone (ex.: badges de status `Pendente`, `Em andamento`, `Resolvido`, mensagens de erro).
- Garanta **áreas de toque mínimas de `48x48` dp** em elementos interativos (`IconButton`, links clicáveis, checkboxes, botões de voto).
- Teste compatibilidade com ampliação de fonte do sistema, prevenindo cortes, truncamentos críticos e sobreposições.

---

## 5. Gerenciamento de Estado e Ciclo de Vida

1. **Estados assíncronos padronizados (`ViewState<T>`, Implementado):**
   - Operações assíncronas nos ViewModels devem transitar explicitamente entre `ViewStatus.initial`, `ViewStatus.loading`, `ViewStatus.success` e `ViewStatus.error`.
   - Proteja operações concorrentes duplicadas (`if (_state.isLoading) return;`) quando aplicável.
   - Em qualquer falha, o estado **deve** sair de `loading` para `error` (a interface nunca pode ficar presa em carregamento).
   - Mantenha estados independentes por feature/ViewModel (não force um estado global monolítico).
2. **Proteção pós-descarte (`SafeChangeNotifier`, Implementado):**
   - ViewModels estendem `SafeChangeNotifier` e notificam via `safeNotifyListeners()`, impedindo chamadas a `notifyListeners()` após `dispose()`.
3. **Ciclo de vida seguro em `StatefulWidget`:**
   - Todo `TextEditingController`, `FocusNode`, `ScrollController` e `StreamSubscription` **deve** ser descartado em `dispose()`.
   - Após qualquer `await` em `State`, verifique `if (!mounted) return;` antes de usar `context` ou `setState`.

---

## 6. Navegação e Formulários

### Navegação e Gerenciamento de Rotas (`Navigator 1.0`, Implementado)
- A solução oficial do projeto é **`Navigator 1.0`** centralizado em `lib/routes/app_routes.dart` (`AppRoutes`), `lib/routes/app_router.dart` (`AppRouter.onGenerateRoute`) e `lib/routes/home_screen.dart` (shell de abas), configurado em `lib/main.dart`. Não substitua por `go_router` ou outra biblioteca sem justificativa técnica comprovada.
- **Centralização e uso obrigatório de rotas nomeadas (Implementado):** todo nome de rota é declarado em `AppRoutes` e toda navegação entre telas utiliza `Navigator.of(context).pushNamed(...)` / `pushReplacementNamed(...)` / `pushNamedAndRemoveUntil(...)`. Não existe mais nenhum `MaterialPageRoute` direto fora de `AppRouter._buildRoute` *(única transição customizada fora do router: `PageRouteBuilder` com `FadeTransition` na saída de `SplashScreen` para `LoginScreen` dentro de `features/auth`)*. É proibido espalhar strings literais de rotas pelo projeto.
- **Isolamento de navegação entre features (Obrigatório):** uma feature (`lib/features/<A>/`) **nunca** deve importar telas ou widgets internos de outra feature (`lib/features/<B>/`) para realizar navegação. Toda transição entre features deve utilizar o sistema centralizado de rotas (`AppRoutes` + `AppRouter`) com argumentos tipados.
- **Parâmetros tipados e validação (Implementado em `AppRouter`):** rotas parametrizadas recebem classes de argumentos tipadas (`IssueDetailRouteArgs`, `RegisterVerifyRouteArgs`) validadas no `AppRouter`. Parâmetros ausentes ou inválidos redirecionam para fallback seguro (`_InvalidRouteScreen` ou `RegisterScreen`) sem lançar exceções não tratadas.
- **Prevenção de duplicação e botão voltar:** use `pushNamedAndRemoveUntil` ao trocar de contexto raiz (ex.: login -> home, logout -> login) e `pushReplacementNamed` ao substituir etapas equivalentes, evitando telas duplicadas na pilha e mantendo comportamento consistente do botão voltar (`PopScope` no `HomeScreen`).
- **Separação de responsabilidades:** regras de negócio ficam nos ViewModels/Repositories; a navegação pertence exclusivamente à camada de apresentação/roteamento.

### Padronização de Formulários
*(Obrigatório para novos formulários; adoção progressiva de `FocusNode`, `textInputAction` e `autofillHints` nos formulários existentes)*
- Use `Form` + `GlobalKey<FormState>` com validadores consistentes, exibindo mensagens de erro próximas aos respectivos campos.
- Identifique claramente campos obrigatórios na interface (rótulo/validação coerente).
- **Prevenção de submissão duplicada:** desabilite o botão de envio (`onPressed: isLoading ? null : _submit`) e bloqueie reentrada durante carregamento.
- **Feedback visual:** exiba indicador de carregamento no botão de ação (`AppPrimaryButton(isLoading: ...)`) durante operações assíncronas.
- **Preservação de dados em falhas recuperáveis:** nunca limpe os `TextEditingController`s quando uma submissão falhar por rede, timeout ou erro de validação; preserve o que o usuário digitou para correção/reintento.
- **Teclado e foco:** configure `keyboardType`, `textInputAction` (`next` / `done`) e `autofillHints` adequados; descarte obrigatoriamente todos os `TextEditingController`s e `FocusNode`s em `dispose()`.
- **Separação de validação:** validação visual/sintática (campo vazio, formato de e-mail, confirmação de senha) fica no formulário; regras de negócio e validações definitivas (unicidade, autenticação, RBAC) ficam no ViewModel/Repository/Backend.

---

## 7. Integração com API, Segurança e Tratamento de Erros

### Fluxo Padronizado de Erros (`Service -> Repository -> ViewModel -> View`)
*(Infraestrutura completa ativa em produção/desenvolvimento com `HttpApiClientService` (JSON + multipart + refresh automático em `401`) e repositórios HTTP reais — `HttpAuthRepository`, `HttpIssueRepository`, `HttpVoteRepository`, `HttpCommentRepository`, `HttpIssueStatusRepository` — mantendo implementações `InMemory*` para testes isolados e modo offline)*
1. **Service:** detecta falhas de comunicação, timeout ou armazenamento seguro e lança `AppException`.
2. **Repository:** converte erros HTTP pelo parser único `AppException.fromApiJson(...)` — respeitando o contrato `ApiErrorResponse` (`statusCode`, `code`, `message`, `details`, `requestId`) — e falhas inesperadas por `AppException.fromError(...)`. Não duplique parsers de erro.
3. **ViewModel:** captura a exceção, transita para `ViewState.error(appException)` e expõe `error` / `errorMessage`.
4. **View:** exibe exclusivamente `error.userMessage` (traduzido por `ErrorMessageMapper` / exibido via `ErrorFeedback.showSnackBar`). **Nunca** exiba stack traces, exceções cruas, detalhes internos ou dados sensíveis na UI.

### Segurança e Armazenamento de Autenticação (Implementado na camada Service/Repository)
1. Credenciais de sessão (`AuthTokensModel`: `accessToken`, `refreshToken`, `expiresAt`) devem ser manipuladas exclusivamente via `SecureStorageService` (`FlutterSecureStorageService` com `flutter_secure_storage`).
2. **Nunca** armazene JWT, senhas ou credenciais em `SharedPreferences`, arquivos comuns ou logs. `AuthTokensModel.toString()` mantém os tokens sempre redigidos (`[REDACTED]`).
3. `logout()` e tratamento de sessão expirada (`handleSessionExpired()` / resposta `401`) devem remover imediatamente as credenciais do armazenamento seguro.
4. Falhas de leitura, gravação, exclusão ou payload corrompido no armazenamento seguro devem ser convertidas em `AppException.storage()`.
5. **Autorização é responsabilidade do backend:** nunca implemente no cliente regras de permissão que substituam validações RBAC da `avisa-mais-api`.

---

## 8. Performance e Otimização

- **Listas extensas:** utilize sempre `ListView.builder` / `ListView.separated` / `SliverList` (construção sob demanda) em vez de `Column` com listas dinâmicas grandes.
- **Paginação (Requisito arquitetural futuro para integração HTTP):** quando a API suportar paginação (`page`, `limit`, `meta`), carregue páginas sob demanda sem buscar coleções inteiras de uma vez.
- **Zero I/O em `build()`:** nunca dispare requisições HTTP, leitura de storage ou inicializações pesadas dentro de `build()`. Acione carregamentos em `initState`, eventos do usuário ou inicialização explícita do ViewModel.
- **Prevenção de chamadas duplicadas:** evite re-disparar requisições em rebuilds; proteja métodos assíncronos no ViewModel contra concorrência duplicada (`if (_state.isLoading) return;`).
- **Reconstruções enxutas:** prefira widgets `const`, limite o escopo de `ListenableBuilder` apenas à subárvore que depende do estado alterado e evite `setState` amplos sem necessidade.
- **Imagens e recursos:** redimensione/comprima imagens antes de upload quando implementado, use `cacheWidth`/`cacheHeight` ou cache apropriado quando houver carregamento remoto de fotos, e evite pré-carregar recursos não utilizados.
- **Cache consciente:** não introduza bibliotecas ou camadas complexas de cache sem necessidade real comprovada.
- **Memória:** descarte controllers, listeners, timers e subscriptions em `dispose()` para evitar vazamentos.

---

## 9. Logs e Diagnóstico

- **Mecanismo centralizado (Implementado):** utilize exclusivamente `AppLogger` (`lib/core/logging/app_logger.dart`, baseado em `dart:developer` sem dependências externas).
- **Proibição total de `print()` e `debugPrint()` direto:** qualquer uso em `lib/` é bloqueado pelo analyzer e pelo `guardrails_test.dart`.
- **Redação obrigatória de segredos:** jamais registre senhas, tokens JWT, headers `Authorization`, códigos OTP ou dados pessoais sensíveis. `AppLogger.sanitize(...)` aplica redação automática como camada adicional de defesa.
- **Desenvolvimento vs. Produção:** `AppLogger` emite `debug` e `info` apenas em desenvolvimento/profile e restringe produção (`kReleaseMode`) a `warning` e `error` sem stack trace bruto.
- **Sobriedade nos logs:** registre apenas falhas relevantes para diagnóstico (erros inesperados, rotas inválidas, falhas de storage/rede); evite poluir logs com cada interação trivial.
- **Proibido exibir stack traces ao usuário:** diagnóstico fica no `AppLogger`; a UI recebe apenas `AppException.userMessage`.
- Não adicione pacotes externos de logging sem justificativa técnica real.

---

## 10. Dependências e Configuração de Ambientes

### Gerenciamento de Dependências (`pubspec.yaml`)
- **Dependências atuais de runtime:** `flutter`, `cupertino_icons`, `flutter_secure_storage`, `http` (cliente HTTP multiplataforma oficial) e `image_picker` (seleção multiplataforma de foto de perfil).
- Antes de adicionar qualquer pacote, verifique se o próprio Flutter/Dart ou o projeto já atendem à necessidade.
- Toda nova dependência exige justificativa técnica clara, avaliação de manutenção ativa, compatibilidade com o SDK (`sdk: ^3.13.2`) e ausência de sobreposição com pacotes existentes.
- Não atualize dependências sem relação direta com a tarefa; quando atualizar, preserve compatibilidade e documente o motivo no PR/relatório.

### Configuração de Ambientes (`AppEnv`, Implementado)
- Os valores abaixo são **exemplos ilustrativos** de uso do `--dart-define` (não representam URLs fixas ou universais obrigatórias — informe o endereço real correspondente ao ambiente no build/execução):
  - **Desenvolvimento local:** `--dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.0.2.2:3000` (emulador Android) ou `--dart-define=API_BASE_URL=http://localhost:3000` (Web/Desktop local; valor padrão do `AppEnv`).
  - **Homologação (`staging`):** `--dart-define=APP_ENV=staging --dart-define=API_BASE_URL=https://<host-de-staging>` (substitua pelo host real de homologação).
  - **Produção (`production`):** `--dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://<host-de-producao>` (substitua pelo host real de produção; `HTTPS` obrigatório).
- **Validação obrigatória (`AppEnv.validate()`, Implementado):** executada no bootstrap (`main.dart`) e na construção de URIs; exige URL HTTP/HTTPS válida com host não vazio, **obriga HTTPS em `production`** e exige `REQUEST_TIMEOUT_SECONDS > 0`.
- **Zero segredos versionados e zero URL fora de `AppEnv` / `ApiEndpoints`:** nunca versione chaves privadas ou senhas no repositório e nunca escreva URLs da API fora de `AppEnv` + `ApiEndpoints`.

---

## 11. Regras Específicas das Funcionalidades do Avisa Mais

> As diretrizes abaixo refletem estritamente o estado real do código e o caminho planejado para integração com a `avisa-mais-api`, **sem inventar endpoints ou contratos**.

1. **Autenticação e gerenciamento de sessão** *(Implementado em `lib/features/auth/`, `ApiClientService`, `HttpAuthRepository`, `SecureStorageService` e `AuthTokensModel` integrado a `/api/v1/auth/*`)*:
   - Fluxos integrados via HTTP: Login (com redirecionamento automático em `403 EMAIL_NOT_VERIFIED`), Cadastro com seleção dinâmica de campus, Verificação OTP (6 dígitos), Reenvio com cooldown, Rotação transparente de Refresh Token e Recuperação de Senha.
   - Armazene tokens exclusivamente via `SecureStorageService`; limpe credenciais imediatamente em `logout()` ou sessão expirada (`401` / `handleSessionExpired()`).
   - Nunca exponha se um e-mail existe ou não em mensagens de erro caso a API retorne mensagem genérica.
2. **Ocorrências, Histórico e Alteração de Status** *(Integrado via HTTP em `lib/features/issues/`, `HttpIssueRepository`, `HttpIssueStatusRepository`, `IssueViewModel`, `HistoryViewModel` e `IssueStatusViewModel` com `/api/v1/issues`, `/api/v1/issues/history`, `/api/v1/issues/{id}`, `/api/v1/issues/{id}/history` e `/api/v1/issues/{id}/status`; paginação sob demanda na UI ainda pendente)*:
   - Criação, edição (`EditIssueDialog`), exclusão lógica (`showDeleteIssueDialog`) e alteração de status (`ChangeStatusDialog`) atualizam reativamente o feed, o histórico e a linha do tempo (`IssueStatusTimeline`), respeitando RBAC na exibição dos controles (autor enquanto `PENDING` para editar/excluir; `STAFF`/`ADMIN` para gestão e transição de status com justificativa obrigatória ao reabrir `RESOLVED`).
   - A seleção de campus/setor usa o catálogo dinâmico retornado pela API (`/api/v1/campuses` e `/api/v1/campuses/{id}/sectors`).
3. **Votações** *(Integrado via HTTP em `HttpVoteRepository`, `IssueVoteSyncCoordinator` e `IssueViewModel` com `PUT`/`DELETE /api/v1/issues/{id}/vote`)*:
   - Aplica atualização otimista com bloqueio de cliques duplicados em voo (`isVoting`), reconcilia com a contagem autoritativa do servidor e executa rollback + `ErrorFeedback` em caso de falha.
   - A unicidade de voto por usuário e o cálculo definitivo pertencem ao backend.
4. **Comentários / Chat** *(Integrado via HTTP em `HttpCommentRepository`, `IssueChatViewModel`, `IssueCommentsSection` e `IssueChatBubble` com `GET`/`POST`/`DELETE /api/v1/issues/{id}/comments`)*:
   - Suporta envio de mensagens, atualização periódica automática na tela de detalhes, exclusão com confirmação (autor ou `STAFF`/`ADMIN`) e preservação do texto digitado em caso de erro de envio.
   - A flag `isOfficial` exibida na UI é dado somente-leitura vindo do servidor (nunca definida pelo cliente com base em regras locais).
5. **Perfis de usuários** *(Integrado via HTTP em `lib/features/profile/`, `lib/features/settings/`, `UserModel`, `CampusModel` e `HttpAuthRepository` com `GET/PATCH /api/v1/users/me`, `POST /api/v1/users/me/password` e `GET /api/v1/campuses`)*:
   - Atualizações de perfil refletem reativamente no `AuthViewModel`, `HomeScreen`, `ProfileScreen` e `SettingsScreen` sem cópias divergentes de estado.
6. **Notificações** *(Apenas toggles locais de preferência na UI de `SettingsScreen`; **sem serviço de push ou backend de notificações implementado**)*:
   - **(Requisito arquitetural futuro):** quando notificações reais forem adicionadas, encapsule permissões/tokens push em um `Service` dedicado em `lib/data/services/` e nunca trate falhas de permissão como erro fatal do app.
7. **Imagens e uploads** *(Integrado via HTTP multipart ao MinIO/S3 com `MediaUploadService`, `ApiClientService.postMultipart`, `IssuePhotoService` e `ProfilePhotoService` usando `POST /api/v1/uploads/issues` e `POST /api/v1/uploads/avatars`)*:
   - Fotos de ocorrências e de perfil são validadas no cliente (PNG/JPG/WEBP, limite 5 MB), enviadas via multipart autenticado para o backend (que revalida *magic bytes*, dimensões e remove EXIF) e persistidas pelas URLs públicas retornadas pelo servidor.
8. **Denúncias e moderação de conteúdo** *(Integrado via HTTP em `lib/features/reports/`, `ReportModel`, `HttpReportRepository`, `InMemoryReportRepository`, `ReportsViewModel`, `ModerationScreen`, `MyReportsScreen` e `showCreateReportDialog` com `/api/v1/reports`, `/api/v1/reports/mine` e `/api/v1/reports/{id}/moderate`)*:
   - Usuários autenticados podem denunciar ocorrências (exceto as próprias) e acompanhar suas denúncias em *Minhas Denúncias* (`/my-reports`).
   - O *Painel de Moderação* (`/moderation`, acessível pelo ícone de escudo no topo da Home com contador de pendentes e por *Configurações*) é exibido exclusivamente para `STAFF`/`ADMIN` (`UserModel.canModerate`) e protegido por guarda visual na tela além da validação autoritativa RBAC no backend.

---

## 12. Pirâmide de Testes e Prevenção de Regressões

| Camada | Localização / Status | O que valida |
|---|---|---|
| **1. Testes Unitários** | `test/unit/` *(Implementado)* | `AppEnv`, `AppLogger`, `AppException`/`ErrorMessageMapper`, `SecureStorageService`, serialização JSON dos models e ViewModels com repositórios simulados (`initial`, `loading`, `success`, `error`, concorrência e `dispose()`) |
| **2. Testes Arquiteturais (Guardrails)** | `test/architecture/` *(Implementado)* | Limites universais de linhas (`<= 300` UI / `<= 250` lógica sem exceções), proibição de `lib/screens/` e `lib/viewmodels/`, isolamento entre features, centralização em `lib/core/theme/`, `AppLogger`, `AppRouter`, proibição de singletons em ViewModels, proibição de `print()`/`debugPrint()`, isolamento de camadas, proibição de credenciais em `SharedPreferences` e zero model duplicado |
| **3. Testes de Widgets e Rotas** | `test/unit/routes/`, `test/widget_test.dart` *(Implementado)* | Renderização de telas/componentes, validação de rotas e parâmetros em `AppRouter`, exibição segura de erros (`ErrorFeedback`) e smoke tests básicos |
| **4. Testes de Integração** | `integration_test/` *(Pendente — ainda não implementado)* | Fluxos integrados rodando em dispositivo/emulador ou exercitando repositórios HTTP reais com o cliente de rede quando a integração com a API existir |
| **5. Testes Ponta a Ponta (E2E)** | *(Pendente — ainda não implementado)* | Validação completa de ponta a ponta com o aplicativo conectado a uma instância real da `avisa-mais-api` em ambiente de teste/staging |

> **Referência histórica da última execução conhecida (`2026-12-24`):** `flutter analyze --fatal-infos --fatal-warnings` (0 issues) e `flutter test` (`79/79`, incluindo `test/architecture/guardrails_test.dart`). Estes resultados refletem apenas a última verificação executada nessa data e **não** representam garantia permanente.

### Política de Verificação Proporcional ao Escopo (Velocidade + Qualidade)
Para não travar a velocidade de desenvolvimento em alterações pequenas, a verificação segue **dois níveis**:

1. **Verificação Rápida (mudanças pequenas e localizadas — ajustes visuais, textos, cores, espaçamentos, pequenas refatorações de widget ou documentação):**
   - Não é obrigatório rodar toda a suíte de testes nem criar novos testes para ajustes puramente visuais/triviais.
   - Execute apenas `flutter analyze --fatal-infos --fatal-warnings` (ou `.\scripts\check.ps1 -Fast`) e, **somente se alterar lógica/comportamento**, rode o teste específico relacionado (`flutter test <caminho_do_teste>`).
2. **Verificação Completa (mudanças de maior impacto — nova feature/tela, ViewModels, Repositories, Models, Rotas, `lib/core/`, segurança, `pubspec.yaml` ou antes de abrir PR / merge em `main`):**
   - Execute `.\scripts\check.ps1` (que roda análise estática estrita + toda a suíte `flutter test`, incluindo `test/architecture/`).

### Regra de Ouro para Bugs (Anti-Regressão)
Ao corrigir bugs de lógica, estado, roteamento ou serialização:
1. Escreva (ou atualize) um teste focado que **reproduz o bug** quando a correção envolver comportamento testável (ajustes puramente visuais/CSS-like não exigem novo teste).
2. Aplique a correção mínima e limpa.
3. Rode o teste específico durante o desenvolvimento e o portão completo (`.\scripts\check.ps1`) antes de abrir PR.

---

## 13. Playbook de Desenvolvimento e Evolução

1. Crie/atualize o model imutável em `lib/data/models/` (com `fromJson`, `toJson`, `copyWith` e testes unitários).
2. Adicione os endpoints em `lib/core/network/api_endpoints.dart` e implemente/atualize o `Service` e o `Repository` (interface + implementação) em `lib/data/`.
3. Crie ou evolua o `ViewModel` em `lib/features/<feature>/viewmodels/` estendendo `SafeChangeNotifier`, com injeção explícita no construtor e `ViewState<T>`, registrando na composição em `lib/core/di/app_dependencies.dart`.
4. Registre novas rotas em `lib/routes/app_routes.dart` e `lib/routes/app_router.dart` com argumentos tipados e validação.
5. Construa a UI em `lib/features/<feature>/views/` e `lib/features/<feature>/widgets/` (subpasta `widgets/<tela>/` para componentes exclusivos de uma tela e `widgets/` para componentes compartilhados da feature), respeitando desde a criação os limites universais (**<= 300 linhas** para UI, **<= 250 linhas** para lógica), tokens de `lib/core/theme/`, responsividade e acessibilidade (`Semantics`). Só promova um componente para `lib/widgets/` quando houver reuso real entre funcionalidades independentes.
6. Escreva testes unitários com repositórios simulados (`test/unit/`) para nova lógica/ViewModels/models e testes de rotas/widgets para novos fluxos críticos.
7. Execute a verificação correspondente ao escopo (rápida durante a iteração e `.\scripts\check.ps1` ao concluir a feature ou abrir PR).

---

## 14. Definição de Pronto (DoD) e Fluxo Git

- Toda alteração deve preservar integralmente todos os guardrails arquiteturais ativos em `test/architecture/guardrails_test.dart` (limites universais de linhas, isolamento entre features, proibição de pastas antigas, DI explícita, segurança e logs).
- Commits seguem **Conventional Commits** (`feat:`, `fix:`, `refactor:`, `test:`, `docs:`, `chore:`).
- Alterações em `pubspec.yaml` devem ser tecnicamente justificadas.
- **Durante o desenvolvimento (mudanças pequenas/visuais/pontuais):**
  ```powershell
  flutter analyze --fatal-infos --fatal-warnings
  # opcional (análise + guardrails rápidos):
  .\scripts\check.ps1 -Fast
  ```
- **Obrigatório ao concluir novas features, alterações críticas (`core/`, `data/`, `routes/`, `viewmodels/`) ou antes de abrir PR / merge em `main`:**
  ```powershell
  .\scripts\check.ps1
  ```
  (Executa: `flutter analyze --fatal-infos --fatal-warnings` e `flutter test`, que já inclui `test/architecture/` em uma única passagem.)
