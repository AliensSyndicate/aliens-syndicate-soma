# Bruci — auditoria (Fase 1) e plano (Fase 2)

Base: `Bruci_Prompt_Completo.docx` (17/12/2026). Estado do repositório em 17/12/2026,
commit `145a861`. Linha de base: `flutter analyze` sem problemas; `flutter test`
com 134 testes passando e 1 falhando (`FeedScreen shows Stories avatars…`, no
código do Feed que será removido).

## Decisões do dono (registradas nesta rodada)

| # | Decisão | Consequência |
|---|---|---|
| D1 | Executar todas as fases em sequência | Entrega incremental, um commit por etapa, direto na `main` |
| D2 | Apagar código e dependências sociais | Feed, check-ins com comentários/reações, Rastro e vídeo saem do código e do Firestore |
| D3 | RevenueCat + FCM + domínio próprio | Compras via RevenueCat; push via `firebase_messaging`; convites por App Links/Universal Links |
| D4 | Renomear `circles` para `groups` | Migração de dados, regras e Functions; ver seção de migração |

Pendências que só o dono resolve (bloqueiam a publicação, não o código):
domínio dos links de convite, conta/chaves do RevenueCat, produtos nas lojas,
chave APNs para o FCM. O código é escrito atrás de interfaces para funcionar
sem elas (backend em memória), como o app já faz hoje.

## 1. Inventário

- Flutter 3.x / Dart ^3.13, ~38 mil linhas em `lib/`, 27 arquivos de teste.
- Camadas: `app/` (injeção `AppServices`), `bootstrap/`, `core/` (tokens,
  l10n pt/en/es, navegação por `AppRouter`), `data/` (models, repositórios
  abstratos, implementações `firebase/`, `memory/`, `local/` Hive),
  `domain/` (regras puras), `features/`, `services/`, `shared/widgets/`.
- Dependências relevantes: Firebase Auth/Firestore/Storage/Functions,
  Google e Apple Sign-In, Hive, `flutter_map` + tiles raster Mapbox
  (`light-v11`, `satellite-streets-v12`), `geolocator`, `battery_plus`,
  `flutter_local_notifications`, `mobile_scanner`, `qr_flutter`, `share_plus`,
  `hugeicons`, `video_player`, `camera`, `webview_flutter`.
- Backend: `functions/` com `connections` (callable: seguir, aceitar, criar
  `connections/{par}`) e `onUserWritten` (gera `userCode` e `searchName`).
  Regras em `firebase/firestore.rules` (344 linhas) e `storage.rules`.
- Navegação atual (`HomeTab`): Home, Feed, Grupos, Conexões, Perfil (5 abas).
  Busca (`SearchScreen`) é placeholder; existe `map_search_sheet.dart` na Home
  que busca membros e lugares.
- Modelo de dados atual (Firestore): `users`, `follow_requests`,
  `follow_relations`, `connections`, `circles/{cid}` (campo `memberIds`) com
  subcoleções `members/{uid}` (perfil + `location` + `sharingLocation` +
  `liveWatchUntil`), `members/{uid}/history`, `places`, `placeAlerts`,
  `events` (+`comments`), `rastros`.

## 2. Divergências com a especificação

| Tema | Hoje | Spec | Ação |
|---|---|---|---|
| Social | Feed, check-in com comentário/reação, Rastro (vídeo), ~8 mil linhas + pacotes `video_player`, `camera` | Remover | Etapa 1 (feita) |
| Abas | Home, Feed, Grupos, Conexões, Perfil | Home, Conexões, Grupos, Perfil; sino de notificações; busca contextual | Etapa 2 |
| Busca Home | Sheet busca membros/lugares do grupo ativo | Conexões, lugares salvos, endereços externos; pin temporário | Etapa 2/3 |
| Mapa | `flutter_map` + tiles Mapbox (não o SDK Mapbox) | Overlays somem em gesto manual, camadas Rua/Satélite/Automático com histerese | Etapa 3, sem trocar de biblioteca |
| Pins | Sem distinção de dado desatualizado vs. não compartilhado | Branco recente, vermelho desatualizado, nenhum se não compartilha | Etapa 3 |
| Lugares | Subcoleção do grupo; qualquer membro edita e exclui; raio no mesmo cadastro | Do criador, "Somente eu" por padrão, `placeShares` por grupo, só criador edita | Etapa 3/4 |
| Privacidade | `sharingLocation` booleano por grupo | Exata / aproximada / não compartilhar por conexão; pausar; temporário; agenda (Plus) | Etapa 4 |
| Grupos | `circles`, add só de conexões, sem convite | `groups`, convite com aceite, link, solicitação aprovada por qualquer membro | Etapa 4 |
| Push | Só notificação local | FCM, com ações Aprovar/Recusar | Etapa 4 |
| Plus | Inexistente (README cita Silver/Gold/Platinum, obsoleto) | Grupo Plus por faixa, titular admin, tolerância 7+7 dias, limpeza | Etapa 5 |
| Segurança | Regras por `memberIds`; histórico legível por qualquer membro | Leitura só por autorizado, status inativo/deletado revoga | Etapa 6 |
| Functions | `connections`, `onUserWritten` | + convites, assinaturas, push, varredura agendada | Etapas 4–5 |
| "Cheguei bem" | Acoplado ao Feed (check-in) | Push para grupos/pessoas, sem chat | Etapa 4 |

Itens do spec já atendidos: Hive offline-first, Google/Apple, 3 idiomas, tokens
e bottom sheets, geofence com histerese, histórico por ponto, bateria,
conexão por código/QR, limite de 51 em grupos comuns.

## 3. Plano por etapas

1. **Remoção social.** Apagar `features/feed`, `features/rastro`,
   `services/rastro`, `domain/rastro`, `data/*rastro*`, `circle_event`,
   `event_comment`, bootstrap fake de rastros, rotas, l10n e testes
   correspondentes; remover `video_player`, `camera` (e `webview_flutter` se
   sem outro uso). Regras: remover `comments` e `rastros`; `events` permanece como evento
   operacional (chegada, saída, bateria, entrada) que alimenta as notificações.
   Script `functions/migrations/cleanup_social.js` limpa dados antigos.
   **Concluída** (Feed, Rastro, comentários, reações e pacotes `video_player`,
   `camera`, `path_provider` removidos; pontes nativas de vídeo apagadas).
2. **Navegação e busca.** `HomeTab` vira home, connections, groups, profile;
   sino de notificações na Home; busca Home limitada a conexões, lugares e
   endereços (geocoding com fallback); busca em Conexões (qualquer pessoa) e
   em Grupos; "Localização não compartilhada" sem posição antiga.
3. **Mapa e locais.** Fade de overlays por gesto (200 ms/1 s/300 ms),
   camadas Rua/Satélite/Automático com histerese e persistência, pins
   branco/vermelho, pressão longa com pin temporário, pin de local salvo,
   tela "Lugares" em Configurações.
4. **Conexões, grupos, privacidade.** Renomear `circles` para `groups`
   (migração), convites e solicitações, privacidade por conexão, temporário,
   "Cheguei bem", FCM.
5. **Plus e cobrança.** `groupSubscriptions`, faixas configuráveis,
   RevenueCat atrás de interface, estados ATIVO/INATIVO/DELETADO por
   timestamps, link de convite com token, upsell de capacidade, Function
   agendada de limpeza com revalidação transacional.
6. **Histórico, alertas e regras.** Histórico Plus de 30 dias com relatórios,
   alertas inteligentes, Acompanhar, Modo Destino; reescrita das regras;
   testes no Emulator Suite.
7. **Testes e entrega.** Unitários, widget, integração, regras; resumo,
   custos e checklist de publicação.

## 4. Migração `circles` → `groups`

- Código Dart: renomear `Circle` para `Group`, `CircleController` para
  `GroupController`, repositórios e testes.
- Firestore: coleção `circles` para `groups` com subcoleções preservadas
  (`members` vira `memberships` no modelo novo). Script idempotente em
  `functions/migrations/` que copia por lotes, marca `migratedAt` e só
  apaga a origem após conferência de contagem. Regras e índices atualizados
  no mesmo deploy; app antigo deixa de funcionar (exige versão mínima).
- Premissa a confirmar: não há usuários reais em produção. Se houver, o
  deploy precisa de janela de manutenção.

## 5. Riscos

- Localização em segundo plano e geofence nunca serão infalíveis em ambiente
  interno; a UI não promete precisão nem alerta garantido.
- Mapa em `flutter_map`: sem inclinação/rotação 3D do SDK Mapbox. O spec
  menciona inclinar; só rotação será tratada, e isso fica registrado.
- Entrada pelo link sem o app (deferred deep link) exige serviço de terceiros
  ou fluxo próprio via loja; implementação inicial recupera o contexto por
  código de convite colado/área de transferência, e isso é uma limitação.
- Preços, raios e limiares são parâmetros configuráveis (Remote Config ou
  constantes isoladas), não decisões fechadas.
- Compras só são verificáveis com contas de teste das lojas; sem elas, o
  fluxo é coberto por testes com backend em memória.

## 6. Estado da implementação (17/12/2026)

Legenda: FEITO = código + teste executado; PARCIAL = existe, mas falta parte do
spec; PENDENTE = não iniciado. Nada abaixo é alegado como pronto sem teste.

| Módulo | Estado | Evidência / o que falta |
|---|---|---|
| Remoção do social (Feed, Rastro, comentários) | FEITO | `flutter test` 111 passando; pacotes e pontes nativas removidos |
| Barra Home/Conexões/Grupos/Perfil, sino, busca | FEITO | `app_navigation_test` |
| Busca Home: conexões do grupo, lugares, endereços externos | PARCIAL | Falta buscar conexões fora do grupo ativo (depende do modelo de privacidade por conexão) |
| Overlays somem em gesto manual (200 ms / 1 s / 300 ms) | FEITO | `map_features_test`, `map_interaction_test`. Só arrastar/zoom/inércia: o mapa não gira nem inclina (limite do `flutter_map`) |
| Camadas Rua/Satélite/Automático com histerese, persistidas | FEITO | `map_interaction_test`; limiares 17,5/16,5 são configuráveis e não validados |
| Pins: branco recente, vermelho desatualizado com horário, nenhum se não compartilha | FEITO | `map_features_test` |
| Pressão longa: pin temporário + sheet (Salvar local/Rota), fecha e remove | FEITO | `map_features_test`; geocodificação externa com fallback para coordenadas |
| Rota com aviso de posição desatualizada | FEITO | Sem teste automatizado (usa `url_launcher`) |
| Atribuição Mapbox/OSM sempre visível | PARCIAL | Texto fixo; falta o logotipo (asset do Mapbox) |
| Locais: só o criador edita/exclui | FEITO | Regras testadas no Emulator; UI somente leitura para não criadores |
| Locais por usuário (`users/{uid}/places`), "Somente eu" por padrão, cópias por grupo em `placeShares`, tela "Meus lugares" | FEITO | `places_ownership_test`, `rules.test.js`, `places_migration.test.js`. A cópia só é aceita se o local do dono lista o grupo (`getAfter`); quem sai do grupo deixa de ser visto. Migração dos locais antigos em `functions/migrations/places_to_owners.js` (dry-run por padrão, não executada). Falta a foto do local |
| Renomear `circles` para `groups` | FEITO | Código, regras, Functions; migração em `functions/migrations/rename_circles_to_groups.js` (não executada) |
| Privacidade por conexão (exata/aproximada/nenhuma), pausa, compartilhar por um tempo | FEITO | `privacy_domain_test`, `privacy_flow_test`, `rules.test.js`. A aproximada é o centro de uma célula de ~1 km, sem endereço/lugar/direção/velocidade. "Compartilhar por 1 h/8 h" termina pelo app: se ele estiver fechado, o encerramento ocorre na próxima abertura |
| Agenda recorrente de compartilhamento (Plus) | PENDENTE | Exige execução em segundo plano/servidor |
| Convites por link/QR com token, expiração, revogação e aprovação por qualquer membro | FEITO | `invites.test.js` (Emulator), `rules.test.js`, `invites_test.dart`. Só o hash do token é guardado; o link aparece uma única vez; capacidade e cobrança revalidadas na aprovação. Quem entra por link começa sem compartilhar |
| Deferred deep link (abrir o app já no convite) | PENDENTE | Precisa do domínio, Universal Links/App Links e `apple-app-site-association`/`assetlinks.json`. Hoje: colar o link ou ler o QR dentro do app |
| Push FCM: aviso de pedido de entrada e "Cheguei bem" | PARCIAL | `functions/push.test.js` (Emulator, FCM simulado), `push_test.dart`, `rules.test.js`. Token em `users/{uid}/devices/{id}` com idioma; texto localizado no servidor; tokens mortos removidos; "Cheguei bem" com limite de 1 a cada 2 min, sem localização; toque abre o grupo. **Falta:** botões Aprovar/Recusar dentro da notificação (hoje o toque abre o grupo, onde estão os botões), push de chegada/saída vindo do servidor (hoje só notificação local), chave APNs, entitlement `aps-environment` e capability Push no Xcode (o `Info.plist` já tem `remote-notification`; não há arquivo `.entitlements`), prova em aparelho real, implantação das Functions |
| Faixas Plus, capacidade e upsell (regra) | FEITO | `plus_domain_test`, `rules.test.js` (vaga extra recusada no servidor) |
| Compra do Plus no app (RevenueCat), upsell, virar Plus, criar grupo Plus, assinaturas | FEITO no código, DESLIGADO sem chaves | `plus_purchase_test`. `purchases_flutter` com `--dart-define=REVENUECAT_ANDROID_KEY/REVENUECAT_IOS_KEY`; sem chave o app não vende (esconde "Tornar Plus"). O app espera o webhook gravar `groupSubscriptions` antes de dizer "pronto" (90 s, depois "ainda confirmando"). Preço exibido é o da loja, nunca o da proposta |
| Titular como administrador exclusivo do grupo Plus | FEITO | Regras (`canManageMembers`), `invites.js` (`not-admin`), telas escondem adicionar/remover/convidar para não titulares. `rules.test.js`, `invites.test.js` |
| Link em grupo Plus entra direto, sem aprovação | FEITO | `invites.test.js`; grupo comum continua com aprovação de qualquer membro |
| Webhook: compra só vale para grupo existente do qual o pagante é membro; só o titular altera depois; renovação segue o `original_transaction_id` | FEITO | `revenuecat.test.js`. O atributo `groupId` do cliente só vale na compra inicial |
| Ciclo 7+7 dias, restauração, limpeza agendada com revalidação | FEITO | `billing.test.js`, `group_cleanup.test.js` (Emulator). Não implantado |
| Webhook RevenueCat | PARCIAL | `revenuecat.test.js`; falta segredo, produtos `bruci_plus_<n>` e SDK no app |
| Acesso por status (inativo/deletado bloqueado) | FEITO | `rules.test.js` |
| Histórico 30 dias, relatórios, alertas inteligentes, Acompanhar, Modo Destino | PENDENTE | |
| Regras: leitura de localização só por autorizado | FEITO | Posição em `members/{uid}/locations/{exact,approx}`; restrição por conexão vence a permissão de grupo (`rules.test.js`). O perfil do membro não carrega mais posição |
| Testes de integração Android/iOS, background, links, pagamentos reais | PENDENTE | Exige dispositivo e contas de loja |

### Observações da etapa Privacidade e Convites

- **Dados antigos:** posições gravadas no documento do membro (formato anterior)
  deixam de ser exibidas e podem ser apagadas; o app passa a gravar só em
  `members/{uid}/locations`. Não há migração: a próxima publicação de cada pessoa
  preenche os novos documentos.
- **Nível padrão:** quem não tem regra própria vê a posição exata (padrão
  configurável em "Demais pessoas"). Quem entra por link não é conexão, então
  cai nesse padrão: vale decidir se ele deve ser mais restritivo.
- **Domínio dos links:** `INVITE_BASE_URL` (dart-define) ainda é um marcador
  (`https://bruci.example`), pois o domínio não foi informado.
- **Índice novo:** `groupInvites (groupId, expiresAt)` em `firestore.indexes.json`;
  precisa de deploy dos índices junto com as regras e as Functions `invites` e
  `onGroupDeleted`.
- **Storage:** `firebase/storage-lifecycle.json` (regra de `rastros/`) foi
  removido do repositório; se a regra já foi aplicada ao bucket, remova-a lá.

### Decisões abertas para o dono

1. Cancelamento voluntário: carência após o fim do período pago? O código usa 0.
2. Domínio dos links de convite e conta RevenueCat com produtos.
3. Chave APNs e configuração do FCM nos dois sistemas.
4. Há usuários reais em produção? Define a janela da migração `circles`→`groups`.
5. Logotipo do Mapbox: fornecer o asset oficial.
6. Quem entra por link deve começar com nível de privacidade mais restrito (ex.: aproximada) em vez de exata?


## Observações do módulo "Locais e push"

- `groups/{gid}/places` virou `groups/{gid}/placeShares`; o local-mestre mora em `users/{uid}/places/{id}` com `sharedGroupIds`. Se o dono sai de um grupo, o mestre ainda o lista, mas as regras escondem as cópias; alertas de outros membros criados a partir dele podem ficar órfãos.
- A exclusão de conta agora apaga também os locais do usuário (e suas cópias), os aparelhos de push e as preferências de privacidade.
- As APIs `getToken`/`onTokenRefresh` do `firebase_messaging` 17 estão marcadas como obsoletas em favor de `register()`/`onRegistered`, que entregam um Firebase Installation ID. Mantive o token clássico porque é o alvo que o Admin SDK (`sendEach`) aceita; migrar exige validar o envio direto por FID.
- Push de grupo em segundo plano com o app morto no iOS depende da chave APNs no Firebase; sem ela, só o Android recebe.
- Decisão em aberto #7: o texto do push de pedido de entrada mostra o nome do solicitante e o nome do grupo na tela bloqueada. Se isso for sensível, trocar por um texto genérico.


## Observações do módulo "Plus: compra e upsell"

- **Plus não é "mais vagas".** Pela spec o grupo comum já comporta 51; as faixas Plus vão de 5 a 100. Um Plus de 5, 10, 20 ou 50 pessoas comporta MENOS que um grupo comum. O produto é o administrador, o link direto e os recursos Plus (histórico etc.), não a capacidade. A tela só oferece faixas que comportam os membros atuais. Decisão em aberto #8: confirmar esse desenho (ou tornar o comum menor/maior).
- **Os recursos Plus ainda não existem.** Histórico de 30 dias, relatórios, alertas inteligentes, Acompanhar, Modo Destino e agenda recorrente estão PENDENTES. O upsell lista só o que existe hoje (administrador e link direto) e diz "em breve" para o resto. **Não publicar a compra nas lojas antes disso**: cobrar por recursos inexistentes é risco de reprovação e de reclamação.
- **Limite das lojas.** Uma conta da Apple/Google tem no máximo uma assinatura ativa por grupo de assinaturas/produto. Pagar por dois grupos da mesma faixa não funciona; faixas diferentes exigem cada produto em um grupo de assinaturas próprio no App Store Connect. Ver decisão #9.
- **Troca de faixa.** No Android usa `StoreProductChangeInfo` com cobrança proporcional; no iOS depende de as faixas estarem no mesmo grupo de assinaturas (upgrade nativo). Configurar no painel das lojas e no RevenueCat; não foi testado.
- **Titular que sai.** A spec diz que o grupo Plus é encerrado e não há transferência. NÃO implementado: hoje o titular pode sair e a assinatura continua cobrando. Decisão #10: o que fazer (apagar o grupo? exigir cancelar antes?).
- **Grupo inativo.** O titular o vê em "Assinaturas Plus" (Configurações) mesmo oculto, com data de exclusão; regularizar o pagamento restaura sozinho. Demais membros não veem nada (grupo oculto), como manda a spec.
- **Pendências de configuração:** conta RevenueCat, produtos `bruci_plus_5/10/20/50/100`, segredo `REVENUECAT_WEBHOOK_AUTH`, URL do webhook no painel, Stripe/Play/Apple e revisão de preços.
