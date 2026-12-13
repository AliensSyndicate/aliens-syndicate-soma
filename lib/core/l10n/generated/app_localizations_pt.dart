// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appName => 'Bruci';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionContinue => 'Continuar';

  @override
  String get actionCreate => 'Criar';

  @override
  String get actionDelete => 'Excluir';

  @override
  String get actionDone => 'Concluir';

  @override
  String get actionNotNow => 'Agora não';

  @override
  String get actionOk => 'OK';

  @override
  String get actionRemove => 'Remover';

  @override
  String get actionRetry => 'Tentar novamente';

  @override
  String get actionSave => 'Salvar';

  @override
  String get actionSkip => 'Pular';

  @override
  String get actionSubmit => 'Enviar';

  @override
  String get welcomeSlide1Title => 'Fique perto de quem importa';

  @override
  String get welcomeSlide1Body =>
      'Veja seu círculo em um mapa privado, em tempo real.';

  @override
  String get welcomeSlide2Title => 'Saiba quando chegarem';

  @override
  String get welcomeSlide2Body =>
      'Receba um alerta quando alguém chegar ou sair de um lugar salvo.';

  @override
  String get welcomeSlide3Title => 'Ajuda na hora certa';

  @override
  String get welcomeSlide3Body =>
      'Envie um SOS ao seu círculo e aos contatos de emergência em segundos.';

  @override
  String get continueWithGoogle => 'Continuar com o Google';

  @override
  String get continueWithApple => 'Continuar com a Apple';

  @override
  String get welcomeTerms =>
      'Ao continuar, você concorda com os Termos de Uso e a Política de Privacidade.';

  @override
  String get onboardingNameTitle => 'Qual é o seu nome?';

  @override
  String get onboardingNameSubtitle => 'Seu círculo verá esse nome no mapa.';

  @override
  String get firstName => 'Nome';

  @override
  String get lastName => 'Sobrenome';

  @override
  String get validationFirstNameRequired => 'Digite seu nome';

  @override
  String get onboardingPhotoTitle => 'Adicione uma foto de perfil';

  @override
  String get onboardingPhotoSubtitle =>
      'Com uma foto, seu círculo encontra você no mapa com facilidade.';

  @override
  String get addPhoto => 'Adicionar foto';

  @override
  String get changePhoto => 'Alterar foto';

  @override
  String get takePhoto => 'Tirar foto';

  @override
  String get chooseFromLibrary => 'Escolher da galeria';

  @override
  String get joinCircleTitle => 'Digite seu código de convite';

  @override
  String get joinCircleSubtitle =>
      'Peça o código de seis caracteres a quem convidou você.';

  @override
  String get inviteCodeHint => 'ABC-DEF';

  @override
  String get inviteCodeHelp => 'Os códigos têm seis letras ou números.';

  @override
  String get createCircleInstead => 'Não tenho código — criar um novo círculo';

  @override
  String get createCircleTitle => 'Dê um nome ao seu círculo';

  @override
  String get createCircleSubtitle =>
      'Por exemplo: Família, Amigos ou Colegas de casa.';

  @override
  String get circleNameHint => 'Nome do círculo';

  @override
  String get validationCircleNameRequired => 'Digite um nome para o círculo';

  @override
  String get roleTitle => 'Qual é o seu papel neste círculo?';

  @override
  String get roleMom => 'Mãe';

  @override
  String get roleDad => 'Pai';

  @override
  String get roleSon => 'Filho';

  @override
  String get roleDaughter => 'Filha';

  @override
  String get roleGrandparent => 'Avô/Avó';

  @override
  String get rolePartner => 'Parceiro(a)';

  @override
  String get roleFriend => 'Amigo(a)';

  @override
  String get roleOther => 'Outro';

  @override
  String inviteTitle(String circle) {
    return 'Convide pessoas para $circle';
  }

  @override
  String get inviteSubtitle =>
      'Compartilhe este código com quem você quer adicionar.';

  @override
  String inviteValidUntil(String date) {
    return 'Código ativo até $date';
  }

  @override
  String get inviteExpired => 'Este código expirou. Crie um novo.';

  @override
  String inviteShareMessage(String circle, String code) {
    return 'Entre no meu círculo \"$circle\" no Bruci com o código $code';
  }

  @override
  String get shareCode => 'Enviar código';

  @override
  String get copyCode => 'Copiar';

  @override
  String get codeCopied => 'Código copiado';

  @override
  String get newCode => 'Novo código';

  @override
  String get permissionLocationTitle => 'Compartilhe sua localização';

  @override
  String get permissionLocationBody =>
      'O Bruci precisa da sua localização \"Sempre\" para que seu círculo veja onde você está e receba alertas de chegada, mesmo com o app fechado.';

  @override
  String get allowLocation => 'Permitir localização';

  @override
  String get permissionLocationDenied =>
      'O acesso à localização está desativado. Ative-o nos Ajustes para que seu círculo veja você.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get permissionNotificationsTitle => 'Ative as notificações';

  @override
  String get permissionNotificationsBody =>
      'Saiba quando alguém chega ou sai, faz check-in, envia um SOS ou está com pouca bateria.';

  @override
  String get allowNotifications => 'Permitir notificações';

  @override
  String get tabLocation => 'Localização';

  @override
  String get tabDriving => 'Direção';

  @override
  String get tabSafety => 'Segurança';

  @override
  String get tabMembership => 'Assinatura';

  @override
  String get settings => 'Configurações';

  @override
  String get mapType => 'Tipo de mapa';

  @override
  String get mapTypeStandard => 'Padrão';

  @override
  String get mapTypeSatellite => 'Satélite';

  @override
  String get mapAttribution => '© Mapbox © colaboradores do OpenStreetMap';

  @override
  String get recenter => 'Centralizar';

  @override
  String get checkIn => 'Check-in';

  @override
  String get checkInSent => 'Check-in enviado ao seu círculo';

  @override
  String get checkInFailed => 'Sua localização ainda não está disponível';

  @override
  String get sos => 'SOS';

  @override
  String get locationOffBanner =>
      'Sua localização está desativada. Seu círculo não consegue ver você.';

  @override
  String get turnOn => 'Ativar';

  @override
  String get sheetPeople => 'Pessoas';

  @override
  String get sheetItems => 'Itens';

  @override
  String get sheetPlaces => 'Lugares';

  @override
  String get addMember => 'Adicionar novo membro';

  @override
  String get addPlace => 'Adicionar novo lugar';

  @override
  String get placesEmptyHint =>
      'Salve lugares como casa, escola ou trabalho para receber alertas de chegada e saída.';

  @override
  String get itemsEmptyTitle => 'Nenhum item ainda';

  @override
  String get itemsEmptyBody =>
      'Rastreadores Bluetooth de objetos não são compatíveis nesta versão.';

  @override
  String get circlesTitle => 'Seus círculos';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membros',
      one: '1 membro',
    );
    return '$_temp0';
  }

  @override
  String get createCircle => 'Criar um círculo';

  @override
  String get joinCircle => 'Entrar em um círculo';

  @override
  String memberYou(String name) {
    return '$name (você)';
  }

  @override
  String atPlace(String place) {
    return 'Em $place';
  }

  @override
  String locationCoordinates(String coordinates) {
    return 'Perto de $coordinates';
  }

  @override
  String sinceTime(String time) {
    return 'Desde $time';
  }

  @override
  String updatedAgo(String ago) {
    return 'Atualizado $ago';
  }

  @override
  String drivingAt(String speed) {
    return 'Dirigindo · $speed';
  }

  @override
  String get locationSharingPaused => 'Compartilhamento de localização pausado';

  @override
  String get locationUnavailable => 'Localização indisponível';

  @override
  String get locationUnavailableHint =>
      'Aguardando este celular compartilhar a localização';

  @override
  String get history => 'Histórico';

  @override
  String get directions => 'Rotas';

  @override
  String get timeNow => 'agora mesmo';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count min',
      one: 'há 1 min',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count h',
      one: 'há 1 h',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count dias',
      one: 'há 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get today => 'Hoje';

  @override
  String get yesterday => 'Ontem';

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count min',
      one: '1 min',
    );
    return '$_temp0';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String unitFeet(String value) {
    return '$value pés';
  }

  @override
  String unitMiles(String value) {
    return '$value mi';
  }

  @override
  String unitMeters(String value) {
    return '$value m';
  }

  @override
  String unitKilometers(String value) {
    return '$value km';
  }

  @override
  String unitMph(String value) {
    return '$value mph';
  }

  @override
  String unitKmh(String value) {
    return '$value km/h';
  }

  @override
  String get editPlace => 'Editar lugar';

  @override
  String get placeName => 'Nome do lugar';

  @override
  String get placeNameHint => 'Casa, Escola, Trabalho…';

  @override
  String get placeAddress => 'Endereço';

  @override
  String get searchAddressHint => 'Buscar um endereço';

  @override
  String get addressNotFound => 'Nenhum endereço encontrado';

  @override
  String get placeMapHint =>
      'Mova o mapa para deixar o pino no centro do lugar.';

  @override
  String get placeRadius => 'Raio';

  @override
  String get validationPlaceNameRequired => 'Digite um nome para o lugar';

  @override
  String get validationPlaceLocationRequired =>
      'Escolha no mapa onde fica o lugar';

  @override
  String get placeAlertsHeader => 'Alertas de lugar';

  @override
  String get placeAlertsLimitBanner =>
      'Seu plano inclui alertas para 2 lugares. Faça upgrade para alertas ilimitados.';

  @override
  String get placeAlertsNoMembers =>
      'Convide pessoas para o seu círculo para receber alertas sobre elas.';

  @override
  String get alertArrives => 'Chega';

  @override
  String get alertLeaves => 'Sai';

  @override
  String get deletePlaceTitle => 'Excluir lugar?';

  @override
  String deletePlaceBody(String place) {
    return '$place e seus alertas serão removidos para todos do círculo.';
  }

  @override
  String historyTitle(String name) {
    return 'Histórico de $name';
  }

  @override
  String historyLimitNote(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Seu plano mostra $days dias de histórico.',
      one: 'Seu plano mostra 1 dia de histórico.',
    );
    return '$_temp0';
  }

  @override
  String get historyEmptyTitle => 'Sem histórico neste dia';

  @override
  String get historyEmptyBody =>
      'Lugares e trajetos aparecem aqui quando a localização é compartilhada.';

  @override
  String tripSummary(String distance, String duration) {
    return 'Trajeto · $distance · $duration';
  }

  @override
  String topSpeed(String speed) {
    return 'Velocidade máxima $speed';
  }

  @override
  String get drivingTitle => 'Direção';

  @override
  String get drivingThisWeek => 'Últimos 7 dias';

  @override
  String get drivesLabel => 'Viagens';

  @override
  String get distanceLabel => 'Distância';

  @override
  String get topSpeedLabel => 'Vel. máxima';

  @override
  String get recentDrives => 'Viagens recentes';

  @override
  String get drivesEmptyTitle => 'Nenhuma viagem ainda';

  @override
  String get drivesEmptyBody =>
      'As viagens são detectadas automaticamente quando a detecção de direção está ativada.';

  @override
  String driveTitle(String distance, String duration) {
    return '$distance · $duration';
  }

  @override
  String get driveDetectionOffBanner =>
      'A detecção de direção está desativada neste celular.';

  @override
  String get driverReportsTitle => 'Relatórios de direção';

  @override
  String get driverReportsBody =>
      'Frenagens bruscas, acelerações rápidas e uso do celular ao volante.';

  @override
  String get driverReportsLimited =>
      'Eventos detalhados de direção exigem sensores de movimento que esta versão ainda não lê.';

  @override
  String get safetyTitle => 'Segurança';

  @override
  String get sosCardTitle => 'Alerta de ajuda SOS';

  @override
  String get sosCardBody =>
      'Avise seu círculo e seus contatos de emergência com a sua localização.';

  @override
  String get safetyFeatures => 'Recursos de segurança';

  @override
  String get emergencyContacts => 'Contatos de emergência';

  @override
  String emergencyContactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contatos',
      one: '1 contato',
      zero: 'Nenhum adicionado',
    );
    return '$_temp0';
  }

  @override
  String get crashDetection => 'Detecção de acidentes';

  @override
  String get crashDetectionBody =>
      'Receba ajuda automaticamente após um acidente de carro.';

  @override
  String get crashDetectionUnavailable =>
      'Exige sensores de movimento que esta versão ainda não lê.';

  @override
  String get driveDetection => 'Detecção de direção';

  @override
  String get driveDetectionBody =>
      'Detecta viagens neste celular para montar os resumos de direção.';

  @override
  String get sosHoldTitle => 'Mantenha pressionado para enviar SOS';

  @override
  String get sosHoldBody =>
      'Seu círculo e seus contatos de emergência receberão sua localização.';

  @override
  String get sosCountdownTitle => 'Enviando SOS';

  @override
  String get sosCountdownBody => 'Cancele agora se foi um engano.';

  @override
  String get sosSentTitle => 'SOS enviado';

  @override
  String get sosSentBody => 'Seu círculo foi avisado com a sua localização.';

  @override
  String get sosSendNow => 'Enviar agora';

  @override
  String get sosImSafe => 'Estou seguro';

  @override
  String sosContactsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contatos de emergência receberão um SMS.',
      one: '1 contato de emergência receberá um SMS.',
      zero: 'Adicione contatos de emergência em Segurança para avisá-los por SMS.',
    );
    return '$_temp0';
  }

  @override
  String sosSms(String name, String link) {
    return '$name enviou um SOS pelo Bruci. Localização: $link';
  }

  @override
  String sosSmsNoLocation(String name) {
    return '$name enviou um SOS pelo Bruci. A localização não está disponível.';
  }

  @override
  String get emergencyContactsBody =>
      'Essas pessoas recebem um SMS com sua localização quando você envia um SOS.';

  @override
  String get contactsEmptyTitle => 'Nenhum contato de emergência';

  @override
  String get contactsEmptyBody =>
      'Adicione alguém de fora do seu círculo que deva ser avisado em uma emergência.';

  @override
  String get addContact => 'Adicionar contato';

  @override
  String get editContact => 'Editar contato';

  @override
  String get contactName => 'Nome';

  @override
  String get contactPhone => 'Número de telefone';

  @override
  String get validationNameRequired => 'Digite um nome';

  @override
  String get validationPhoneInvalid => 'Digite um número de telefone válido';

  @override
  String get deleteContactTitle => 'Remover este contato?';

  @override
  String get membershipTitle => 'Assinatura';

  @override
  String get currentPlan => 'Plano atual:';

  @override
  String get tierFree => 'Grátis';

  @override
  String get tierSilver => 'Silver';

  @override
  String get tierGold => 'Gold';

  @override
  String get tierPlatinum => 'Platinum';

  @override
  String get featureUnlimitedPlaceAlerts => 'Alertas de lugar ilimitados';

  @override
  String featurePlaceAlertsLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alertas para $count lugares',
      one: 'Alertas para 1 lugar',
    );
    return '$_temp0';
  }

  @override
  String featureHistoryDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dias de histórico de localização',
      one: '1 dia de histórico de localização',
    );
    return '$_temp0';
  }

  @override
  String get featureCrashDetection => 'Detecção de acidentes';

  @override
  String get featureDriverReports => 'Relatórios de direção';

  @override
  String get featureSos => 'Alerta de ajuda SOS';

  @override
  String get planIncluded => 'Incluído no seu plano';

  @override
  String upgradeTo(String plan) {
    return 'Fazer upgrade para $plan';
  }

  @override
  String get purchaseTitle => 'Assinaturas';

  @override
  String get membershipNote =>
      'Os recursos dos planos são listados para comparação. Os preços são exibidos pela loja na compra.';

  @override
  String circleSettingsHeader(String circle) {
    return 'Configurações do círculo · $circle';
  }

  @override
  String get universalSettingsHeader => 'Configurações gerais';

  @override
  String get circleManagement => 'Gerenciar círculo';

  @override
  String get smartNotifications => 'Notificações inteligentes';

  @override
  String get locationSharing => 'Compartilhamento de localização';

  @override
  String get account => 'Conta';

  @override
  String get distanceUnits => 'Unidades de distância';

  @override
  String get unitsAutomatic => 'Automático';

  @override
  String get unitsImperial => 'Milhas';

  @override
  String get unitsMetric => 'Quilômetros';

  @override
  String get privacySecurity => 'Privacidade e segurança';

  @override
  String get about => 'Sobre';

  @override
  String get signOut => 'Sair';

  @override
  String get signOutConfirmTitle => 'Sair da conta?';

  @override
  String get signOutConfirmBody =>
      'Seu círculo continuará vendo sua última localização até você entrar novamente.';

  @override
  String get accountDetails => 'Dados da conta';

  @override
  String get email => 'E-mail';

  @override
  String get signInMethod => 'Forma de login';

  @override
  String get providerGoogle => 'Google';

  @override
  String get providerApple => 'Apple';

  @override
  String get providerUnknown => 'Desconhecida';

  @override
  String get savedConfirmation => 'Salvo';

  @override
  String get deleteAccount => 'Excluir conta';

  @override
  String get deleteAccountTitle => 'Excluir sua conta?';

  @override
  String get deleteAccountBody =>
      'Você sairá de todos os seus círculos e seus dados serão apagados. Isso não pode ser desfeito.';

  @override
  String get circleName => 'Nome do círculo';

  @override
  String get renameCircle => 'Renomear círculo';

  @override
  String membersHeader(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membros',
      one: '1 membro',
    );
    return '$_temp0';
  }

  @override
  String get adminLabel => 'Administrador';

  @override
  String get makeAdmin => 'Tornar administrador';

  @override
  String get removeAdmin => 'Remover status de administrador';

  @override
  String get removeFromCircle => 'Remover do círculo';

  @override
  String removeMemberTitle(String name) {
    return 'Remover $name?';
  }

  @override
  String get removeMemberBody =>
      'A pessoa deixará de ver este círculo e você deixará de ver a localização dela.';

  @override
  String get leaveCircle => 'Sair do círculo';

  @override
  String leaveCircleTitle(String circle) {
    return 'Sair de $circle?';
  }

  @override
  String get leaveCircleBody =>
      'Você deixará de compartilhar sua localização com este círculo.';

  @override
  String get locationSharingBody =>
      'Escolha quais círculos podem ver sua localização. Com o compartilhamento desativado, o círculo vê que sua localização está pausada.';

  @override
  String get sharingOn => 'Compartilhando sua localização';

  @override
  String get sharingOff => 'Localização pausada';

  @override
  String get alertsOn => 'Alertas ativados';

  @override
  String get alertsOff => 'Alertas desativados';

  @override
  String get otherAlertsHeader => 'Outros alertas';

  @override
  String get lowBatteryAlerts => 'Bateria fraca';

  @override
  String get lowBatteryAlertsBody =>
      'Quando a bateria do celular de alguém chegar a 10%';

  @override
  String get checkInAlerts => 'Check-ins';

  @override
  String get checkInAlertsBody => 'Quando alguém fizer check-in';

  @override
  String get sosAlerts => 'Alertas de SOS';

  @override
  String get sosAlertsBody => 'Quando alguém enviar ou cancelar um SOS';

  @override
  String get permissionsHeader => 'Permissões';

  @override
  String get locationPermission => 'Localização';

  @override
  String get notificationPermission => 'Notificações';

  @override
  String get notificationPermissionBody => 'Toque para permitir notificações';

  @override
  String get permissionAlways => 'Sempre';

  @override
  String get permissionWhileInUse => 'Durante o uso do app';

  @override
  String get permissionDenied => 'Não permitido';

  @override
  String get permissionServiceOff =>
      'Os serviços de localização estão desativados';

  @override
  String get dataHeader => 'Seus dados';

  @override
  String get privacyBody =>
      'Sua localização é compartilhada apenas com os círculos dos quais você participa e somente enquanto o compartilhamento está ativado. O histórico de localização é guardado por círculo. Ao excluir sua conta, seu perfil é apagado e você sai de todos os círculos.';

  @override
  String versionLabel(String version) {
    return 'Versão $version';
  }

  @override
  String get mapDataSource => 'Dados do mapa';

  @override
  String get sessionExpiredTitle => 'Sessão encerrada';

  @override
  String notifArrived(String name, String place) {
    return '$name chegou em $place';
  }

  @override
  String notifLeft(String name, String place) {
    return '$name saiu de $place';
  }

  @override
  String notifCheckIn(String name) {
    return '$name fez check-in';
  }

  @override
  String get notifCheckInNoAddress => 'Abra o Bruci para ver onde';

  @override
  String notifSos(String name) {
    return '$name enviou um SOS';
  }

  @override
  String get notifSosBody => 'Abra o Bruci para ver a localização';

  @override
  String notifSosCancelled(String name) {
    return '$name está em segurança e cancelou o SOS';
  }

  @override
  String notifLowBattery(String name) {
    return 'A bateria de $name está fraca';
  }

  @override
  String notifLowBatteryBody(int level) {
    return 'Bateria em $level%';
  }

  @override
  String notifJoined(String name, String circle) {
    return '$name entrou em $circle';
  }

  @override
  String notifCircleBody(String circle) {
    return '$circle';
  }

  @override
  String get channelPlaceAlerts => 'Alertas de lugar';

  @override
  String get channelSafety => 'Alertas de segurança';

  @override
  String get channelBattery => 'Alertas de bateria';

  @override
  String get channelCheckIns => 'Check-ins e novidades do círculo';

  @override
  String get backgroundNotificationTitle =>
      'O Bruci está compartilhando sua localização';

  @override
  String get backgroundNotificationText =>
      'Seu círculo pode ver onde você está.';

  @override
  String get errorNetwork =>
      'Sem conexão com a internet. Tente novamente quando estiver on-line.';

  @override
  String get errorPermissionDenied => 'Você não tem permissão para fazer isso.';

  @override
  String get errorNotFound => 'Não encontramos isso.';

  @override
  String get errorInvalidInviteCode =>
      'Esse código não é válido. Confira e tente novamente.';

  @override
  String get errorExpiredInviteCode => 'Esse código expirou. Peça um novo.';

  @override
  String get errorAlreadyMember => 'Você já está neste círculo.';

  @override
  String get errorAuthCancelled => 'O login foi cancelado.';

  @override
  String get errorAuthFailed =>
      'Não conseguimos fazer seu login. Tente novamente.';

  @override
  String get errorAuthProviderUnsupported =>
      'Essa forma de login não está disponível neste aparelho.';

  @override
  String get errorAccountDisabled => 'Esta conta foi desativada.';

  @override
  String get errorSessionExpired => 'Sua sessão expirou. Entre novamente.';

  @override
  String get errorRequiresRecentLogin =>
      'Por segurança, entre novamente e tente outra vez.';

  @override
  String get errorBackendUnavailable =>
      'O login não está disponível: o serviço em nuvem desta versão não está configurado.';

  @override
  String get errorPurchaseUnavailable =>
      'As assinaturas ainda não estão disponíveis nesta versão.';

  @override
  String get errorPlaceAlertLimit =>
      'Seu plano inclui alertas para 2 lugares. Desative os alertas de outro lugar ou faça upgrade.';

  @override
  String get errorNotAdmin =>
      'Somente administradores do círculo podem fazer isso.';

  @override
  String get errorLastAdmin =>
      'Torne outra pessoa administradora antes de sair.';

  @override
  String get errorLocationServicesDisabled =>
      'Os serviços de localização estão desativados neste aparelho.';

  @override
  String get errorLocationPermissionDenied =>
      'É preciso permitir a localização para compartilhá-la.';

  @override
  String get errorUnknown => 'Algo deu errado. Tente novamente.';
}
