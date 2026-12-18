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
| Busca Home: conexões do grupo, conexões fora do grupo, lugares, endereços externos | FEITO | `widget_test`, `push_test` (busca por conexão fora do grupo leva à aba Conexões; não há posição dela neste mapa, então não se inventa pin) |
| Overlays somem em gesto manual (200 ms / 1 s / 300 ms) | FEITO | `map_features_test`, `map_interaction_test`. Só arrastar/zoom/inércia: o mapa não gira nem inclina (limite do `flutter_map`) |
| Camadas Rua/Satélite/Automático com histerese, persistidas | FEITO | `map_interaction_test`; limiares 17,5/16,5 são configuráveis e não validados |
| Pins: branco recente, vermelho desatualizado com horário, nenhum se não compartilha | FEITO | `map_features_test` |
| Pressão longa: pin temporário + sheet (Salvar local/Rota), fecha e remove | FEITO | `map_features_test`; geocodificação externa com fallback para coordenadas |
| Rota com aviso de posição desatualizada | FEITO | Sem teste automatizado (usa `url_launcher`) |
| Atribuição Mapbox/OSM sempre visível | PARCIAL | Texto fixo visível; falta o logotipo oficial (asset da Mapbox, precisa ser fornecido) |
| Locais: só o criador edita/exclui | FEITO | Regras testadas no Emulator; UI somente leitura para não criadores |
| Locais por usuário (`users/{uid}/places`), "Somente eu" por padrão, cópias por grupo em `placeShares`, tela "Meus lugares" | FEITO | `places_ownership_test`, `rules.test.js`, `places_migration.test.js`. A cópia só é aceita se o local do dono lista o grupo (`getAfter`); quem sai do grupo deixa de ser visto. Migração dos locais antigos em `functions/migrations/places_to_owners.js` (dry-run por padrão, não executada). Foto do local: FEITO (Storage `placePhotos/{dono}/{id}.jpg`, regra só do dono, 5 MB; copiada para as cópias do grupo; apagada com o local). Verificado em produção no Galaxy S10 (upload, documento e cópia com `photoUrl`) |
| Renomear `circles` para `groups` | FEITO | Código, regras, Functions; migração em `functions/migrations/rename_circles_to_groups.js` (não executada) |
| Privacidade por conexão (exata/aproximada/nenhuma), pausa, compartilhar por um tempo | FEITO | `privacy_domain_test`, `privacy_flow_test`, `rules.test.js`. A aproximada é o centro de uma célula de ~1 km, sem endereço/lugar/direção/velocidade. "Compartilhar por 1 h/8 h" termina pelo app: se ele estiver fechado, o encerramento ocorre na próxima abertura |
| Convites por link/QR com token, expiração, revogação e aprovação por qualquer membro | FEITO | `invites.test.js` (Emulator), `rules.test.js`, `invites_test.dart`. Só o hash do token é guardado; o link aparece uma única vez; capacidade e cobrança revalidadas na aprovação. Quem entra por link começa sem compartilhar |
| Links de convite (App Link) | FEITO no Android; iOS pendente de conta Apple | `https://bruci-edc57.web.app/invite/<token>` no Firebase Hosting (`firebase/hosting`), `assetlinks.json` publicado (assinatura de debug; trocar pela de release), filtro `autoVerify` no manifesto, pacote `app_links`; verificado no Galaxy S10 (`pm get-app-links` = verified e o link abre a tela de convite preenchida; nunca entra sozinho). Página de aterrissagem com link da Play e botão copiar. `Runner.entitlements` (`applinks:` e `aps-environment`) criado e ligado ao projeto. **Falta:** `apple-app-site-association` (precisa do Team ID da Apple) e o deferred deep link de quem ainda não tem o app (precisa da ficha nas lojas) |
| Push FCM: pedido de entrada, "Cheguei bem", chegada/saída e eventos do Modo Destino | FEITO no Android; iOS pendente de chave APNs | `push.test.js`, `event_push.test.js` (Emulator), `push_test.dart`. Função `onEventCreated` (implantada) envia chegada/saída (só a quem tem alerta no lugar) e eventos de viagem; texto localizado no servidor, sem coordenadas, evento com mais de 10 min é ignorado. Sem duplicar: o app usa o id do evento como `tag` (Android) e `apns-collapse-id` (iOS), e ignora a cópia em primeiro plano. Verificado no Galaxy S10: evento gravado → notificação "Ana Teste chegou em Escola" com `tag=<eventId>`. Toque abre o grupo (onde estão Aprovar/Recusar). **Falta:** botões Aprovar/Recusar dentro da notificação, chave APNs e capability Push no Xcode (o `.entitlements` já existe), prova em iPhone real |
| Faixas Plus, capacidade e upsell (regra) | FEITO | `plus_domain_test`, `rules.test.js` (vaga extra recusada no servidor) |
| Compra do Plus no app (Google Play Billing direto), upsell, virar Plus, criar grupo Plus, assinaturas | FEITO no código (Android); iOS fora do escopo por ora | `plus_purchase_test`, `google_play_billing_test`. Pacote `in_app_purchase`; a compra leva uid do pagante (`obfuscatedAccountId`) e id do grupo (`obfuscatedProfileId`). O app entrega o token a `claimPlayPurchase`, só confirma (acknowledge) se o servidor aceitar (senão o Google devolve o dinheiro em 3 dias) e espera `groupSubscriptions` antes de dizer "pronto" (90 s, depois "ainda confirmando"). Preço exibido é o da loja, nunca o da proposta. Fora do Android não vende |
| Titular como administrador exclusivo do grupo Plus | FEITO | Regras (`canManageMembers`), `invites.js` (`not-admin`), telas escondem adicionar/remover/convidar para não titulares. `rules.test.js`, `invites.test.js` |
| Link em grupo Plus entra direto, sem aprovação | FEITO | `invites.test.js`; grupo comum continua com aprovação de qualquer membro |
| Servidor lê pagante, grupo, produto e vencimento da API do Google (`subscriptionsv2`), não do app: compra só vale para grupo existente do qual o pagante é membro; só o titular altera depois; eventos de token antigo (upgrade) não encurtam o período | FEITO | `play_billing.test.js` (9 casos) |
| Ciclo 7+7 dias, restauração, limpeza agendada com revalidação | FEITO | `billing.test.js`, `group_cleanup.test.js` (Emulator). Não implantado |
| Cobrança no servidor: `claimPlayPurchase` (callable) e `onPlayNotification` (Pub/Sub `play-rtdn`) | FEITO no código | `play_billing.test.js`. Precisa de: conta de serviço das Functions com permissão no Play Console e o tópico `play-rtdn` ligado em Monetização (ver "Troca de RevenueCat por Google Play direto") |
| Acesso por status (inativo/deletado bloqueado) | FEITO | `rules.test.js` |
| Histórico Plus de 30 dias (regras, retenção, limpeza ao sair) | FEITO | Só grava e lê com Plus ativo; só quem vê a localização exata do dono lê; `purgeOldHistory` diário e `onMemberDeleted` |
| Relatórios de deslocamento (distância, tempo, lugares visitados) | FEITO | Resumo do dia e relatório de 7/30 dias na tela de histórico |
| Modo Destino (destino salvo/novo, saída/chegada, encerramento) | FEITO | Plus; viagem fica só no aparelho; avisos por eventos do grupo |
| Alertas inteligentes | FEITO (parada longa e atraso); padrões incomuns NÃO | Atraso: ao iniciar a viagem a pessoa pode informar a previsão de chegada (15 min/30 min/1 h/2 h); passado o horário sem chegar, os avisados recebem um aviso neutro (`destinationDelayed`). `destination_trip_test`. "Padrões incomuns" não foi feito de propósito (decisão #12 abaixo) |
| Acompanhar (pedido + aceite explícito, revogável) | FEITO | Aceite de até 12 h aplicado pelas regras; push só para quem é acompanhado |
| Agenda recorrente de compartilhamento (Plus) | FEITO, com limite | `sharing_schedule_test`. Roda no aparelho; ver observações |
| Titular que sai do grupo Plus | FEITO | `history.test.js`, `plus_purchase_test`. Grupo encerrado (inativo já, exclusão após a retenção); renovações não o reativam |
| Regras: leitura de localização só por autorizado | FEITO | Posição em `members/{uid}/locations/{exact,approx}`; restrição por conexão vence a permissão de grupo (`rules.test.js`). O perfil do membro não carrega mais posição |
| Testes de integração Android/iOS, background, pagamentos reais | PENDENTE | Exige iPhone, movimento real, duas contas e contas de loja |

### Observações da etapa Privacidade e Convites

- **Dados antigos:** posições gravadas no documento do membro (formato anterior)
  deixam de ser exibidas e podem ser apagadas; o app passa a gravar só em
  `members/{uid}/locations`. Não há migração: a próxima publicação de cada pessoa
  preenche os novos documentos.
- **Nível padrão:** quem não tem regra própria vê a posição exata (padrão
  configurável em "Demais pessoas"). Quem entra por link não é conexão, então
  cai nesse padrão: vale decidir se ele deve ser mais restritivo.
- **Domínio dos links:** `https://bruci-edc57.web.app` (Firebase Hosting); `INVITE_BASE_URL` (dart-define) permite trocar por um domínio próprio.
- **Índice novo:** `groupInvites (groupId, expiresAt)` em `firestore.indexes.json`;
  precisa de deploy dos índices junto com as regras e as Functions `invites` e
  `onGroupDeleted`.
- **Storage:** `firebase/storage-lifecycle.json` (regra de `rastros/`) foi
  removido do repositório; se a regra já foi aplicada ao bucket, remova-a lá.

### Decisões abertas para o dono

1. Cancelamento voluntário: carência após o fim do período pago? O código usa 0.
2. Conta RevenueCat com produtos (o domínio dos links é `bruci-edc57.web.app`; um domínio próprio exige trocar `INVITE_BASE_URL`, o Hosting, o manifesto e o `assetlinks.json`).
3. Chave APNs e configuração do FCM nos dois sistemas.
4. Há usuários reais em produção? Define a janela da migração `circles`→`groups`.
5. Logotipo do Mapbox: fornecer o asset oficial (ou autorizar o download).
6. Quem entra por link deve começar com nível de privacidade mais restrito (ex.: aproximada) em vez de exata?


## Observações do módulo "Locais e push"

- `groups/{gid}/places` virou `groups/{gid}/placeShares`; o local-mestre mora em `users/{uid}/places/{id}` com `sharedGroupIds`. Se o dono sai de um grupo, o mestre ainda o lista, mas as regras escondem as cópias; alertas de outros membros criados a partir dele podem ficar órfãos.
- A exclusão de conta agora apaga também os locais do usuário (e suas cópias), os aparelhos de push e as preferências de privacidade.
- As APIs `getToken`/`onTokenRefresh` do `firebase_messaging` 17 estão marcadas como obsoletas em favor de `register()`/`onRegistered`, que entregam um Firebase Installation ID. Mantive o token clássico porque é o alvo que o Admin SDK (`sendEach`) aceita; migrar exige validar o envio direto por FID.
- Push de grupo em segundo plano com o app morto no iOS depende da chave APNs no Firebase; sem ela, só o Android recebe.
- Decisão em aberto #7: o texto do push de pedido de entrada mostra o nome do solicitante e o nome do grupo na tela bloqueada. Se isso for sensível, trocar por um texto genérico.


## Observações do módulo "Plus: compra e upsell"

- **Plus não é "mais vagas".** Pela spec o grupo comum já comporta 51; as faixas Plus vão de 5 a 100. Um Plus de 5, 10, 20 ou 50 pessoas comporta MENOS que um grupo comum. O produto é o administrador, o link direto e os recursos Plus (histórico etc.), não a capacidade. A tela só oferece faixas que comportam os membros atuais. Decisão em aberto #8: confirmar esse desenho (ou tornar o comum menor/maior).
- **Atualização:** histórico, relatórios, Modo Destino, Acompanhar, parada longa, atraso e agenda recorrente existem. O texto do upsell não promete mais nada "em breve" (padrões incomuns não foram feitos, ver decisão #12). Falta só a conta RevenueCat e os produtos nas lojas.
- **Limite das lojas.** Uma conta da Apple/Google tem no máximo uma assinatura ativa por grupo de assinaturas/produto. Pagar por dois grupos da mesma faixa não funciona; faixas diferentes exigem cada produto em um grupo de assinaturas próprio no App Store Connect. Ver decisão #9.
- **Troca de faixa.** No Android usa `StoreProductChangeInfo` com cobrança proporcional; no iOS depende de as faixas estarem no mesmo grupo de assinaturas (upgrade nativo). Configurar no painel das lojas e no RevenueCat; não foi testado.
- **Titular que sai.** A spec diz que o grupo Plus é encerrado e não há transferência. Atualização: resolvido no módulo "Agenda e titular" (abaixo).
- **Grupo inativo.** O titular o vê em "Assinaturas Plus" (Configurações) mesmo oculto, com data de exclusão; regularizar o pagamento restaura sozinho. Demais membros não veem nada (grupo oculto), como manda a spec.
- **Pendências de configuração:** permissão da conta de serviço no Play Console, notificações em tempo real (tópico `play-rtdn`), envio da versão ao Google e revisão de preços (iOS/Apple fora do escopo por ora).


## Observações do módulo "Histórico e Modo Destino"

- **Histórico é recurso Plus.** `groups/{g}/members/{u}/history` só aceita escrita com a assinatura Plus ativa e só é lido pelo dono ou por quem o dono deixa ver a localização EXATA (mesmo nível de privacidade da posição ao vivo) enquanto ele compartilha. O app só grava histórico em grupos Plus ativos (`TrackingContext.historyGroupIds`); em grupo comum a posição é compartilhada, mas nada fica guardado. Pontos na fila com mais de 30 dias são descartados antes do envio.
- **Retenção.** `purgeOldHistory` (a cada 24 h) apaga o que passa de 30 dias (consulta `collectionGroup` com índice em `history.timestamp`, já em `firestore.indexes.json`) e `onMemberDeleted` apaga histórico, posições e acompanhamentos de quem sai do grupo. Se o Plus vence, o histórico existente fica ilegível (regra exige Plus ativo) e some em até 30 dias; o grupo inativo/excluído segue a rotina de exclusão já existente.
- **Quem lê o histórico de outra pessoa** é quem já vê a posição exata dela. Se ela restringir alguém, o histórico some para essa pessoa. A pessoa pode apagar o próprio histórico (botão na tela).
- **Relatórios** são calculados no aparelho, a partir dos pontos baixados (um dia por vez na linha do tempo, 7/30 dias no relatório). Mostram sempre que se baseiam só no que foi registrado. Correção incluída: o trajeto agora começa onde a parada anterior terminou (antes a distância deixava de fora o primeiro trecho).
- **Modo Destino.** A viagem fica só no aparelho (Hive) e os avisos (saiu, chegou, encerrou, parou há um tempo) são eventos do grupo, só permitidos pelas regras com Plus ativo. Os avisos levam o nome do destino que a pessoa escolheu, nunca coordenadas. "Chegou" só vale depois de "saiu"; leituras imprecisas são ignoradas; a viagem se encerra sozinha após 12 h. Limites (200 m para sair, 150 m para chegar, 30 min / 100 m para parada) são parâmetros do `DestinationTripEngine`, **não validados**.
- **Os avisos não afirmam emergência.** Textos neutros ("parado há um tempo no caminho"), e a tela explica que a chegada vem da localização e pode atrasar ou falhar.
- **Acompanhar.** Documento `groups/{g}/follows/{follower_target}`: quem acompanha pede, só a pessoa acompanhada aceita (até 12 h; o app oferece 4 h) e qualquer um encerra. Com aceite válido e Plus ativo as regras liberam a posição EXATA dela para quem pediu, mesmo que ela o tenha restringido; isso está dito na tela de aceite. Push de pedido só para a pessoa acompanhada. O aceite expira sozinho; documentos vencidos ficam sem efeito (não há limpeza automática além da saída do grupo).
- **Entrega dos avisos de viagem.** Chegam por evento do grupo como os de chegada/saída em lugares: em segundo plano dependem do mesmo mecanismo (foreground service no Android). Não há push do servidor para eles; seria o próximo passo se for preciso garantir entrega com o app fechado.
- **Não feito:** alerta de atraso (precisa de horário esperado ou estimativa de rota, que a spec não define), "padrões incomuns" (precisa de baseline por pessoa e política de falsos positivos; a spec proíbe afirmar emergência por inferência) e agenda recorrente de compartilhamento.
- **Decisão em aberto #11:** o aceite do Acompanhar revela a posição exata mesmo a quem o dono restringiu. Se preferir, restringir a "durante a viagem ativa".


## Observações do módulo "Agenda e titular"

- **Agenda recorrente (Plus).** Por grupo: dias da semana e janela de horário (pode atravessar a meia-noite; a madrugada conta no dia em que a janela começou). Fica só no aparelho (Hive, por pessoa) e é aplicada por um relógio de 1 min que só existe enquanto há agenda ligada. Só age na VIRADA (abre/fecha): uma pausa manual no meio da janela vale até a próxima virada. Não mexe em nada sem Plus ativo nem durante um compartilhamento temporário. Ao entrar em uma janela já aberta (abrir o app) o estado é aplicado uma vez.
- **Limite da agenda:** sem o app em execução (e sem o serviço de localização no Android) a virada só é aplicada na próxima vez que o app rodar. Fazer no servidor não resolveria: quem liga/desliga a coleta é o aparelho. A agenda também é apagada ao sair da conta (limpeza do cache). Como o histórico, a agenda só vale em grupo Plus ativo.
- **Titular que sai.** `onMemberDeleted` chama `endGroupIfPayerLeft`: se quem saiu é o `ownerUid`, a assinatura recebe `ended: true`, `activeUntil = agora` e `deleteAfter = agora + 7 dias`. O grupo some para todos na hora, os dados ficam preservados pela retenção (a spec manda não apagar dado pago sem conciliar) e a exclusão agendada o apaga depois. `ended` faz o webhook ignorar renovações (não reativa). **A assinatura na loja NÃO é cancelada pelo app**: o aviso ao sair diz para cancelar na loja. Se o titular era o único membro o grupo é apagado e o mesmo vale.
- **Atraso: implementado (18/12) com horário informado pela pessoa.** Como a spec não define estimativa de rota, o atraso só existe quando quem viaja informa a previsão de chegada ao iniciar; passado o horário sem chegar, o aviso é neutro ("ainda não chegou") e só funciona com o aparelho ligado. **Padrões incomuns: NÃO implementados, de propósito:** exigem baseline por pessoa e política de falsos positivos, e a spec proíbe afirmar emergência por inferência não confirmada (decisão #12). O texto do upsell já não promete nada "em breve".

## Implantação em bruci-edc57 (2026-12-18)

- Implantados: regras e índices do Firestore; Functions `connections`, `onUserWritten`, `invites`, `onGroupDeleted`, `arrivedSafe`, `onJoinRequestCreated`, `cleanupDeletedGroups`, `purgeOldHistory`, `onMemberDeleted`, `onFollowCreated`.
- (Histórico) `billingWebhook` do RevenueCat foi implantado e depois substituído pela cobrança direta do Google Play; ver a seção "Troca de RevenueCat por Google Play direto".
- Migração `circles → groups` aplicada em cópia (2 grupos, 107 documentos). Origem `circles` e Feed/Rastro (Firestore e Storage `rastros/`) apagados depois de conferir que `groups` contém tudo. `places_to_owners`: 0 locais, nada a migrar.
- Divergência de regras (limitação do Firestore): consultas de lista não conseguem checar a assinatura de cada grupo nem `createdBy` de cada cópia de local. Por isso `groups` e `placeShares` têm `list` só por pertencimento; `get` e o conteúdo (membros, posições, histórico, eventos) continuam bloqueados em grupo inativo. Cópias de locais de quem saiu são apagadas por `purgeMemberData`.
- Verificado no Galaxy S10 (Android 12): app abre logado, lista o grupo migrado, abre detalhes, cria e revoga link de convite (Function `invites`), token de push registrado, posição atualizando; sem `PERMISSION_DENIED`. Não testado: fluxos Plus (exigem assinatura real) e Modo Destino/Acompanhar em movimento.
- Teste Plus em produção (2026-12-18, dados de teste removidos depois): grupo temporário + evento INITIAL_PURCHASE no webhook → o app mostrou "Grupo Plus · até 10 pessoas · pago até 17 de jan." e os botões Modo Destino/Agenda; busca de endereço, iniciar e encerrar viagem funcionaram (evento `destinationEnded` gravado pelas regras, só em grupo Plus) e o histórico passou a gravar pontos no grupo Plus. Não testado: sair e chegar de verdade em deslocamento, Acompanhar com duas contas, compra real nas lojas.

## Rodada final (2026-12-18)

- Push de chegada/saída e de eventos de viagem agora sai do servidor (`onEventCreated`, implantada em `southamerica-east1`); a notificação local segue existindo para o aparelho de quem está com o app aberto, com o mesmo `tag`, então não duplica.
- Atraso no Modo Destino: ver "Alertas inteligentes". Verificado em produção no Galaxy S10: previsão de 15 min aparece como "Previsto para HH:MM" e, passado o horário sem chegar, o app gravou o evento `destinationDelayed` (acordado pelas regras, só grupo Plus). Dados de teste removidos.
- Busca da Home encontra conexões que não estão no grupo ativo; o toque abre a aba Conexões.
- Foto do local (Storage `placePhotos`, regra implantada). Editor com seleção/troca/remoção; lista de lugares e busca mostram a foto.
- Dados fictícios de layout (membros falsos no mapa e notificações de exemplo) deixaram de aparecer em produção: só com `--dart-define=LAYOUT_SAMPLES=true`.
- Dependências Firebase alinhadas: `firebase_core` 5.3.0, `firebase_auth` 7.2.0, `cloud_firestore` 7.3.0, `firebase_storage` 14.2.0 (resolve o conflito do SDK iOS 13.3 no Swift Package Manager). Android (`flutter build apk --debug`) e iOS (`flutter build ios --simulator --no-codesign`) compilam.
- Tela `SearchScreen` (placeholder "Em breve") removida: não era alcançável.
- Testes: `flutter test` 191 passando, `flutter analyze` sem alertas, `cd functions && npm test` 78 passando.

### O que NÃO está fechado (depende de algo fora do código)

1. Cobrança: ver a seção "Troca de RevenueCat por Google Play direto" (permissão no Play Console, tópico `play-rtdn`, envio da versão).
2. iOS: Team ID da Apple (para `apple-app-site-association`), chave APNs, capability Push no Xcode, build assinado e teste em iPhone.
3. SHA-256 da chave de release (Play) para o `assetlinks.json`; hoje só a de debug está publicada.
4. Logotipo oficial do Mapbox (asset a ser fornecido).
5. Botões Aprovar/Recusar dentro da notificação (hoje o toque abre o grupo).
6. Deferred deep link para quem ainda não tem o app (precisa da ficha nas lojas).
7. Provas com movimento real e duas contas (Acompanhar, chegada/saída ao deslocar-se, push entre aparelhos) e compras reais.



## Troca de RevenueCat por Google Play direto (2026-12-18)

Decisão: sem RevenueCat. A cobrança usa o Google Play Billing direto e o servidor valida na API do Google.

**Código (feito e testado)**
- App: `lib/services/billing/google_play_billing_service.dart` (pacote `in_app_purchase`). `purchases_flutter` e as chaves `REVENUECAT_*` saíram; o build não precisa de nenhuma chave. Só vende no Android.
- Servidor: `functions/play_billing.js` — `claimPlayPurchase` (o app entrega o token após comprar) e `onPlayNotification` (Pub/Sub `play-rtdn`: renovação, cancelamento, falha de cobrança, expiração, reembolso). Em ambos o estado é buscado na API (`purchases.subscriptionsv2.get`), nunca derivado do texto da notificação. `revenuecat.js` e o segredo `REVENUECAT_WEBHOOK_AUTH` não são mais usados.
- Ciclo de cobrança inalterado (`billing.js`: 7 dias de carência + 7 de retenção).
- Play Console: 5 assinaturas `bruci_plus_5/10/20/50/100`, plano base `monthly` (mensal, renova sozinho), só no Brasil, ativas. Preços de partida R$ 9,90 / 14,90 / 24,90 / 49,90 / 89,90 (não validados).
- Testes: `flutter test` 200, `flutter analyze` limpo, `cd functions && npm test` 82. Android e iOS (simulador) compilam.

**Falta (depende de permissões/ações no Play Console e no Google Cloud)**
1. (Feito em 2026-12-18) Conta de serviço das Functions (`721493156271-compute@developer.gserviceaccount.com`) convidada em Usuários e permissões do Play Console com "Ver dados financeiros" e "Gerenciar pedidos e assinaturas"; API Google Play Android Developer ativada no projeto `bruci-edc57` (feito).
2. (Feito em 2026-12-18; notificação de teste do Play chegou à `onPlayNotification` com 200) Tópico Pub/Sub `play-rtdn` (criado no deploy) com `google-play-developer-notifications@system.gserviceaccount.com` como publicador, e ligado em Play Console > Monetização > Configuração de monetização.
3. Functions `claimPlayPurchase` (us-central1) e `onPlayNotification` (us-east1) implantadas; `billingWebhook` removida (feito).
4. Enviar a versão ao Google, instalar pelo Play como testador de licença e fazer uma compra real; sem isso a cobrança não foi provada ponta a ponta.
