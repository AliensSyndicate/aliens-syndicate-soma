# Bruci (aliens-syndicate-Bruci)

Aplicativo Flutter (Android e iOS) de compartilhamento de localização em
grupos privados, construído com implementação própria tomando o Life360 como
referência de experiência.

> **Local do projeto:** o ambiente do Craft Anything só permite gravar dentro
> desta pasta `app/`. Para colocá-lo em `~/Workspace/aliens-syndicate-Bruci`,
> copie esta pasta inteira para lá (o nome do pacote Dart é `bruci`, porque
> nomes de pacote Dart não aceitam hífen).
>
> Atenção: já existe outra pasta `~/Workspace/aliens-syndicate-bruci` (o Mac
> não diferencia maiúsculas) com um projeto Flutter diferente, com histórico
> git próprio. Ela não foi criada nem alterada por este trabalho; copiar esta
> pasta por cima substituiria aquele projeto. Este projeto está em
> `~/Documents/Craft Anything/com-life360-android-safetymapd-26-47-0/app`.

## 1. Como a referência foi analisada (e o limite disso)

O trabalho rodou em **modo sala limpa**: o arquivo `.xapk` do Life360 não foi
aberto, listado, executado nem descompilado, e **não havia capturas de tela**
da referência no projeto. Toda a reprodução vem do comportamento publicamente
conhecido do app. Por isso, **nenhum valor visual ou numérico foi verificado
contra o original**; todos estão marcados como estimados em `MECHANICS.md`.
Para fidelidade pixel a pixel é preciso fornecer capturas de cada tela ou
ativar o modo Deep no Craft Anything.

## 2. Funcionalidades identificadas no Life360 (conhecimento público, não verificado)

Mapa em tela cheia com membros do grupo · seletor de grupo · lista
Pessoas / Itens / Lugares · detalhe do membro (endereço, "desde", bateria) ·
histórico de localização por dia · lugares com raio (geofence) e alertas de
chegada/saída por membro · check-in · contatos de
emergência · detecção de direção e resumo semanal · relatórios de direção e
detecção de acidentes (premium) · planos Free/Silver/Gold/Platinum · gestão do
grupo (adicionar só conexões, sem administradores, remoção direta por qualquer membro, sair) · compartilhamento
de localização por grupo · notificações inteligentes (bateria fraca,
check-ins) · onboarding (nome, foto, criar grupo, permissões) ·
rastreadores Bluetooth (Itens) · conta e exclusão de conta.

## 3. Funcionalidades implementadas no Bruci

| Funcionalidade | Estado |
|---|---|
| Login Google e Apple (Firebase Auth), logout, persistência/restauração de sessão, expiração de sessão com aviso, erros traduzidos | Implementado; requer credenciais do projeto Firebase para funcionar de fato |
| Onboarding: nome, foto, criar grupo, permissões de localização ("Sempre") e notificações | Implementado |
| Mapa com pinos dos membros, lugares com raio, seletor de grupo, tipo de mapa, recentralizar, check-in, chave de compartilhamento (também no menu rápido do Android) | Implementado (mapa OpenStreetMap via flutter_map) |
| Folha arrastável Pessoas / Itens / Lugares e painel do membro (histórico, rotas, check-in) | Implementado; Itens mostra estado vazio (sem suporte a rastreadores Bluetooth) |
| Localização em tempo real e em segundo plano, bateria, endereço, "desde", estado desatualizado/pausado | Implementado (serviço em primeiro plano no Android; background location no iOS) |
| Geofencing com histerese, eventos de chegada/saída, alertas por membro e por lugar, limite de 2 lugares no plano Free | Implementado |
| Histórico por dia (rota + linha do tempo de paradas e trajetos), limitado por plano | Implementado |
| Detecção de direção por velocidade, resumo de 7 dias, lista de viagens | Implementado |
| Contatos de emergência (CRUD com validação) | Implementado |
| Página Grupos: grade de quadrados com as fotos dos membros e "+" para adicionar pessoas, botão Criar grupo embaixo | Implementado |
| Gestão do grupo sem administrador: todos editam nome, foto e descrição, adicionam e removem membros (sem votação), até 51 membros por grupo; sair; o grupo só é excluído quando o último membro sai, apagando tudo dentro dele em batch; compartilhamento de localização por grupo | Implementado; os arquivos de vídeo dos Rastros no Storage não são apagados junto (expiram sozinhos) |
| Adicionar pessoas a um grupo: só quem já é conexão (seguido e seguidor); não há código, link, QR Code, busca nem pedido de entrada; quem é adicionado começa com a localização desligada | Implementado; a tela Conexões (seguir, aceitar, criar a conexão) ainda é um placeholder: as regras só deixam o backend criar `connections/{par}`, então no app real ninguém consegue ser adicionado até ela existir |
| Compartilhamento de localização por grupo, notificações inteligentes, unidades, privacidade, sobre, excluir conta | Implementado |
| Planos (comparação Silver/Gold/Platinum) | Tela implementada; **compra não conectada** (mostra aviso) |
| Detecção de acidentes e relatórios detalhados de direção | Não implementados: exigem sensores de movimento; aparecem como recurso premium com aviso |
| Notificações push quando o app está fechado | Não implementado: exige Cloud Functions + FCM (ver pendências) |

## 4. Telas reproduzidas

Splash · Boas-vindas (carrossel + Google/Apple) · Nome · Foto ·
Criar grupo · Adicionar membros · Permissão de
localização · Permissão de notificações · Início com abas (Localização,
Direção, Segurança, Assinatura) · Seletor de grupos · Detalhe do membro ·
Histórico do membro · Adicionar/editar lugar · Contatos de emergência ·
Configurações · Conta · Gestão do grupo · Compartilhamento de localização ·
Notificações inteligentes · Detecção de direção · Privacidade e segurança ·
Sobre.

## 5. Estrutura de diretórios

```
lib/
  main.dart                     entrada (+ opções --screenshot / --self-test)
  app/                          BruciApp, raiz por estágio da sessão, injeção (AppServices/AppScope)
  bootstrap/                    inicialização de produção, backends em memória, captura de tela, autoteste
  core/
    design/tokens/              um arquivo por categoria de token (cores, fundo, texto, bordas, paddings,
                                margens, espaçamentos, larguras, alturas, tamanhos, ícones, fontes, pesos,
                                alturas de linha, espessuras, raios, sombras, elevações, opacidades,
                                durações, curvas, mapa, estilos de texto)
    design/app_theme.dart       tema Material montado só com tokens
    l10n/arb/                   app_en.arb (en-US), app_pt.arb (pt-BR), app_es.arb (es-ES)
    l10n/                       resolução de idioma, formatadores regionais, mensagens de erro
    navigation/                 rotas e roteador
    errors/ utils/              exceções do app, geodésia, relógio
  data/
    models/                     modelos tipados (usuário, grupo, membro, localização, lugar, alerta,
                                ponto de histórico, evento, viagem, contato, configurações, sessão)
    repositories/               contratos (interfaces) — a UI só depende deles
    firebase/                   implementações Firestore/Auth/Storage + mapeamento de erros
    local/                      Hive: esquema versionado, adapters manuais, configurações, fila offline, cache
    memory/                     implementações em memória (testes e autoteste)
  domain/                       regras de negócio puras: geofence, direção, linha do tempo, planos,
                                presença
  services/                     GPS (geolocator), bateria, geocodificação, rastreador, notificações,
                                despachante de alertas, ações externas (compartilhar, rotas, SMS), fotos
  features/                     uma pasta por funcionalidade (auth, onboarding, session, circles, home,
                                map, places, history, driving, safety, membership, settings)
  shared/widgets/               componentes reutilizáveis (botão, campo, ícone, avatar, cabeçalho,
                                barra inferior, item de lista, card, diálogo, bottom sheet, switch,
                                checkbox, seletor, abas segmentadas, bateria, carregamento, erro,
                                estado vazio, marcadores de mapa, mapa, selo premium)
firebase/                       firestore.rules, storage.rules, firestore.indexes.json
test/                           testes de domínio, idiomas, fluxos de grupo e widgets
```

## 6. Arquitetura

Camadas: **apresentação** (features + shared/widgets) → **controladores**
(`ChangeNotifier`) → **domínio** (regras puras) → **repositórios**
(interfaces) → **fontes** (Firebase, Hive, serviços do dispositivo). Nenhuma
tela importa Firebase ou Hive. A injeção é feita por `AppServices` +
`AppScope`; trocar Firebase por outro backend significa implementar as
interfaces de `data/repositories`. Cada funcionalidade pode ser removida
retirando sua pasta em `features/` e sua rota.

## 7. Dependências

flutter_localizations, intl · hive, hive_flutter · firebase_core,
firebase_auth, cloud_firestore, firebase_storage · google_sign_in,
sign_in_with_apple, crypto (nonce da Apple) · hugeicons (único conjunto de
ícones) · geolocator, geocoding, battery_plus · flutter_map, latlong2 ·
flutter_local_notifications · share_plus, url_launcher, image_picker.

## 8. Serviços Firebase configurados

Authentication (Google, Apple) · Cloud Firestore (usuários, grupos,
membros, lugares, alertas, eventos, histórico, viagens, conexões) ·
Cloud Storage (fotos de perfil) · regras de segurança em `firebase/`.

**Para ativar:** `flutterfire configure` com o seu projeto (gera
`google-services.json` e `GoogleService-Info.plist`), ative Google e Apple no
console, publique as regras com `firebase deploy --only firestore,storage`.
No iOS, adicione o `REVERSED_CLIENT_ID` como URL scheme e a capability
"Sign in with Apple". Sem configuração, o app abre normalmente e o login
mostra a mensagem "o serviço em nuvem desta versão não está configurado".

## 9. Testes e validações executados

- `flutter analyze`: sem problemas.
- `flutter test`: 19 testes passando (geofence com histerese, detecção de
  direção, regras de plano, linha do tempo, mesmas chaves
  nos 3 idiomas, resolução automática de idioma, fluxo login → perfil →
  grupo → convite, limite de alertas, publicação de localização e eventos
  de chegada/saída, pausa de compartilhamento, expiração de sessão, telas de
  boas-vindas e mapa).
- `flutter build apk --debug`: Android compila (compileSdk 37, minSdk 23,
  desugaring ativado).
- `flutter build ios --no-codesign --debug`: iOS compila (sem assinatura;
  rodar em aparelho exige sua equipe Apple).
- Build macOS (desktop, usado só para as verificações automáticas; roda sem
  sandbox para poder gravar arquivos) e opções `--screenshot` (abre sem
  roubar o foco, desenha ~120 quadros e salva PNG) e `--self-test` (roda o app
  com dados de teste em memória e mede: deslocamento de 420 m em 8 leituras de
  GPS, troca das 4 abas, criação de lugar, chegada detectada, check-in,
  notificação de alerta de outro membro, e presença de pinos, lista de
  pessoas, bateria, seletor de grupo, Check-in, chave de compartilhamento, tipo de mapa e abas na tela).
  Resultado: os 3 passos passam.
- O verificador automático do Craft Anything classificou este projeto como
  "jogo" e por isso espera um projeto Unity. O Bruci é um **aplicativo**
  Flutter (Android/iOS), como pedido no briefing e confirmado pelo
  proprietário ("não vamos utilizar Unity neste projeto"); essa classificação
  vem da configuração do projeto no Craft Anything, não do código. A
  comparação automática dele ficou sem verificação. Os nomes `move/act/hud`
  do autoteste e o arquivo `mechanics.json` são apenas o formato exigido por
  essa ferramenta; no app eles significam "o usuário se desloca no mapa",
  "chegada a um lugar, check-in e alerta" e "informações na tela".

## 10. Divergências e limitações conhecidas

- Visual e números **não verificados** contra o original (sem capturas, sala
  limpa). Fonte do sistema no lugar da tipografia própria da referência; logo
  provisório.
- Mapa: OpenStreetMap (sem chave). Os servidores públicos do OSM não são
  adequados para produção; troque por um provedor de tiles próprio ou Google
  Maps (requer chave).
- Itens (rastreadores Bluetooth), detecção de acidentes e eventos detalhados de
  direção não foram implementados (dependem de hardware/sensores).
- Notificações chegam enquanto o app está vivo (primeiro plano ou serviço de
  localização no Android). Com o app encerrado é preciso FCM + Cloud Functions.
- No iOS, se o sistema encerrar o app, o rastreamento só retoma ao reabrir
  (não há monitoramento de mudanças significativas).
- Compras de assinatura não conectadas à App Store / Google Play.
- Login Google/Apple, Firestore e Storage não puderam ser testados de ponta a
  ponta sem credenciais; também não houve teste em aparelho físico.

## 11. Pendências reais

1. Criar/conectar o projeto Firebase e publicar as regras.
2. Testar em aparelhos Android e iOS reais (permissões "Sempre", segundo plano).
3. Cloud Function para enviar push (FCM) a partir de `circles/{id}/events`.
4. Provedor de mapas de produção.
5. Integração de compras (StoreKit / Play Billing) para os planos.
6. Capturas da referência para ajustar o visual tela a tela.
