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
      'Veja seu grupo em um mapa privado, em tempo real.';

  @override
  String get welcomeSlide2Title => 'Saiba quando chegarem';

  @override
  String get welcomeSlide2Body =>
      'Receba um alerta quando alguém chegar ou sair de um lugar salvo.';

  @override
  String get welcomeSlide3Title => 'Avise que você está bem';

  @override
  String get welcomeSlide3Body =>
      'Faça check-in com um toque para seu grupo saber que você está bem.';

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
  String get onboardingNameSubtitle => 'Seu grupo verá esse nome no mapa.';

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
      'Com uma foto, seu grupo encontra você no mapa com facilidade.';

  @override
  String get addPhoto => 'Adicionar foto';

  @override
  String get changePhoto => 'Alterar foto';

  @override
  String get takePhoto => 'Tirar foto';

  @override
  String get chooseFromLibrary => 'Escolher da galeria';

  @override
  String get createGroupTitle => 'Dê um nome ao seu grupo';

  @override
  String get createGroupSubtitle =>
      'Por exemplo: Família, Amigos ou Colegas de casa.';

  @override
  String get groupNameHint => 'Nome do grupo';

  @override
  String get validationGroupNameRequired => 'Digite um nome para o grupo';

  @override
  String get permissionLocationTitle => 'Permitir acesso à localização';

  @override
  String get permissionLocationBody =>
      'Para esse recurso funcionar por completo, é necessário permitir o acesso total (\"Sempre\") à sua localização. Assim seu grupo vê onde você está e recebe alertas mesmo com o app fechado.';

  @override
  String get allowLocation => 'Permitir localização';

  @override
  String get permissionLocationDenied =>
      'O acesso à localização está desativado. Ative o acesso completo nos Ajustes do dispositivo para continuar.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get permissionNotificationsTitle => 'Permitir notificações';

  @override
  String get permissionNotificationsBody =>
      'Para receber alertas de chegada, saída, check-in e bateria baixa, é necessário permitir o envio completo de notificações no seu dispositivo.';

  @override
  String get allowNotifications => 'Permitir notificações';

  @override
  String get permissionNotificationsDenied =>
      'As notificações estão desativadas. Ative-as nos Ajustes do dispositivo para receber os alertas.';

  @override
  String get permissionCameraTitle => 'Permitir uso da câmera';

  @override
  String get permissionCameraBody =>
      'Para usar este recurso, é necessário permitir o acesso completo à câmera do seu dispositivo.';

  @override
  String get allowCamera => 'Permitir câmera';

  @override
  String get permissionCameraDenied =>
      'O acesso à câmera está desativado. Ative-o nos Ajustes do dispositivo para continuar.';

  @override
  String get permissionPhotosTitle => 'Permitir acesso às fotos';

  @override
  String get permissionPhotosBody =>
      'Para escolher uma imagem da sua biblioteca, é necessário permitir o acesso às fotos do seu dispositivo.';

  @override
  String get allowPhotos => 'Permitir fotos';

  @override
  String get permissionPhotosDenied =>
      'O acesso às fotos está desativado. Ative-o nos Ajustes do dispositivo para continuar.';

  @override
  String get tabHome => 'Home';

  @override
  String get tabLocation => 'Localização';

  @override
  String get tabGroups => 'Grupos';

  @override
  String get tabSearch => 'Busca';

  @override
  String get tabConnections => 'Conexões';

  @override
  String get tabProfile => 'Perfil';

  @override
  String get comingSoonTitle => 'Em breve';

  @override
  String get comingSoonBody =>
      'Esta área está em construção e chegará em uma próxima atualização.';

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
  String get checkInSent => 'Check-in enviado ao seu grupo';

  @override
  String get checkInFailed => 'Sua localização ainda não está disponível';

  @override
  String get sheetPeople => 'Pessoas';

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
  String get groupsTitle => 'Seus grupos';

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
  String get createGroup => 'Criar um grupo';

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
  String get placeAlertsNoMembers =>
      'Convide pessoas para o seu grupo para receber alertas sobre elas.';

  @override
  String get alertArrives => 'Chega';

  @override
  String get alertLeaves => 'Sai';

  @override
  String get deletePlaceTitle => 'Excluir lugar?';

  @override
  String deletePlaceBody(String place) {
    return '$place e seus alertas serão removidos para todos do grupo.';
  }

  @override
  String historyTitle(String name) {
    return 'Histórico de $name';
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
  String get distanceLabel => 'Distância';

  @override
  String get topSpeedLabel => 'Vel. máxima';

  @override
  String get validationNameRequired => 'Digite um nome';

  @override
  String groupSettingsHeader(String group) {
    return 'Configurações do grupo · $group';
  }

  @override
  String get universalSettingsHeader => 'Configurações gerais';

  @override
  String get groupManagement => 'Gerenciar grupo';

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
      'Seu grupo continuará vendo sua última localização até você entrar novamente.';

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
      'Você sairá de todos os seus grupos e seus dados serão apagados. Isso não pode ser desfeito.';

  @override
  String get groupName => 'Nome do grupo';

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
  String get leaveGroup => 'Sair do grupo';

  @override
  String leaveGroupTitle(String group) {
    return 'Sair de $group?';
  }

  @override
  String get leaveGroupBody =>
      'Você deixará de compartilhar sua localização com este grupo.';

  @override
  String get locationSharingBody =>
      'Escolha quais grupos podem ver sua localização. Com o compartilhamento desativado, o grupo vê que sua localização está pausada.';

  @override
  String get sharingToastOn => 'Compartilhamento de localização ligado';

  @override
  String get sharingToastOff => 'Compartilhamento de localização desligado';

  @override
  String get sharingOn => 'Localização compartilhada';

  @override
  String get sharingOff => 'Localização não compartilhada';

  @override
  String get sharingPauseTooltip => 'Pausar compartilhamento de localização';

  @override
  String get sharingResumeTooltip => 'Retomar compartilhamento de localização';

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
      'Sua localização é compartilhada apenas com os grupos dos quais você participa e somente enquanto o compartilhamento está ativado. O histórico de localização é guardado por grupo. Ao excluir sua conta, seu perfil é apagado e você sai de todos os grupos.';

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
  String notifLowBattery(String name) {
    return 'A bateria de $name está fraca';
  }

  @override
  String notifLowBatteryBody(int level) {
    return 'Bateria em $level%';
  }

  @override
  String notifJoined(String name, String group) {
    return '$name entrou em $group';
  }

  @override
  String notifGroupBody(String group) {
    return '$group';
  }

  @override
  String get channelPlaceAlerts => 'Alertas de lugar';

  @override
  String get channelBattery => 'Alertas de bateria';

  @override
  String get channelCheckIns => 'Check-ins e novidades do grupo';

  @override
  String get backgroundNotificationTitle =>
      'O Bruci está compartilhando sua localização';

  @override
  String get backgroundNotificationText => 'Seu grupo pode ver onde você está.';

  @override
  String get errorNetwork =>
      'Sem conexão com a internet. Tente novamente quando estiver on-line.';

  @override
  String get errorPermissionDenied => 'Você não tem permissão para fazer isso.';

  @override
  String get errorNotFound => 'Não encontramos isso.';

  @override
  String get errorAlreadyMember => 'Você já está neste grupo.';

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
  String get errorLocationServicesDisabled =>
      'Os serviços de localização estão desativados neste aparelho.';

  @override
  String get errorLocationPermissionDenied =>
      'É preciso permitir a localização para compartilhá-la.';

  @override
  String get errorUnknown => 'Algo deu errado. Tente novamente.';

  @override
  String get searchTitle => 'Buscar';

  @override
  String get searchHint => 'Buscar pessoas ou lugares';

  @override
  String get searchRecents => 'Recentes';

  @override
  String get searchEmptyTitle => 'Nenhum resultado';

  @override
  String get searchEmptyBody => 'Tente outro nome ou lugar.';

  @override
  String get groupsEmptyTitle => 'Você ainda não está em nenhum grupo';

  @override
  String get groupsEmptyBody =>
      'Crie um grupo. Depois você pode adicionar membros entre as suas conexões.';

  @override
  String get groupDetailTitle => 'Grupo';

  @override
  String get groupEditTitle => 'Editar grupo';

  @override
  String get groupDescription => 'Descrição';

  @override
  String get groupDescriptionHint => 'Sobre o que é este grupo? (opcional)';

  @override
  String get groupLocationHeader => 'Localização';

  @override
  String get groupShareLocation => 'Compartilhar minha localização';

  @override
  String get groupShareLocationBody =>
      'Só vale para este grupo. Desligado, o grupo vê que sua localização está pausada.';

  @override
  String get groupAddPeople => 'Adicionar membros';

  @override
  String get groupAddConnectionsOnly =>
      'Só suas conexões podem ser adicionadas a um grupo. Para adicionar alguém novo, conecte-se antes. Quem você adiciona começa com o compartilhamento de localização desligado.';

  @override
  String get groupAddNoConnectionsTitle => 'Você ainda não tem conexões';

  @override
  String get groupAddNoConnectionsBody =>
      'Só quem é conexão sua pode ser adicionado a um grupo. Conecte-se com alguém primeiro e depois adicione aqui.';

  @override
  String get groupAddAction => 'Adicionar';

  @override
  String get groupAddAlreadyIn => 'Já está no grupo';

  @override
  String groupMemberAdded(String name) {
    return '$name foi adicionado(a) ao grupo';
  }

  @override
  String get errorNotConnected =>
      'Você só pode adicionar pessoas com quem está conectado.';

  @override
  String get groupAddDescription => 'Adicionar descrição';

  @override
  String get groupShareLocationShort => 'Compartilhar neste grupo';

  @override
  String get groupAddPeopleSub => 'membros';

  @override
  String get groupYou => 'Você';

  @override
  String get groupRemoveMember => 'Remover membro';

  @override
  String groupRemoveTitle(String name) {
    return 'Remover $name do grupo?';
  }

  @override
  String get groupRemoveBody =>
      'O membro sai do grupo na hora e deixa de ver a localização de todos.';

  @override
  String get groupRemoveAction => 'Remover';

  @override
  String groupMemberRemoved(String name) {
    return '$name foi removido(a) do grupo';
  }

  @override
  String get groupRemoveHint =>
      'Qualquer membro pode remover outro. O membro sai do grupo na hora.';

  @override
  String get groupRemoveNoMembersTitle => 'Ninguém mais no grupo';

  @override
  String get groupRemoveNoMembersBody =>
      'Você é o único membro, então não há ninguém para remover. Para encerrar o grupo, saia dele.';

  @override
  String get groupLeaveLastBody =>
      'Você é o último membro: o grupo e tudo dentro dele serão excluídos.';

  @override
  String errorGroupFull(int max) {
    return 'Este grupo está cheio: comporta até $max membros.';
  }

  @override
  String get groupCreateTitle => 'Novo grupo';

  @override
  String get groupCreateNoConnections =>
      'Você pode criar o grupo agora e adicionar membros depois, quando tiver conexões.';

  @override
  String groupCreateWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Criar com $count membros',
      one: 'Criar com 1 membro',
    );
    return '$_temp0';
  }

  @override
  String get groupCreateWithoutMembers => 'Criar sem membros';

  @override
  String get connectionsTabFollowing => 'Seguindo';

  @override
  String get connectionsTabFollowers => 'Seguidores';

  @override
  String get connectionsSearchHint => 'Buscar por nome ou código';

  @override
  String get connectionsScan => 'Ler QR Code';

  @override
  String get connectionsMyQr => 'Meu QR Code';

  @override
  String get connectionsFollow => 'Seguir';

  @override
  String get connectionsFollowBack => 'Seguir de volta';

  @override
  String get connectionsRequested => 'Solicitado';

  @override
  String get connectionsCancelRequest => 'Cancelar';

  @override
  String get connectionsUnfollow => 'Deixar de seguir';

  @override
  String get connectionsRemove => 'Remover';

  @override
  String get connectionsRemoveFollower => 'Remover seguidor';

  @override
  String get connectionsAccept => 'Aceitar';

  @override
  String get connectionsReject => 'Recusar';

  @override
  String get connectionsRejected => 'Solicitação recusada.';

  @override
  String get connectionsMutual => 'Conexão mútua';

  @override
  String get connectionsFollowedBy => 'Segue você';

  @override
  String get connectionsIncomingRequest => 'Solicitação recebida';

  @override
  String get connectionsPendingRequests => 'Solicitações pendentes';

  @override
  String get connectionsFollowingEmptyTitle => 'Você ainda não segue ninguém';

  @override
  String get connectionsFollowingEmptyBody =>
      'Encontre pessoas pelo nome, código ou QR Code.';

  @override
  String get connectionsFollowersEmptyTitle => 'Você ainda não tem seguidores';

  @override
  String get connectionsFollowersEmptyBody =>
      'Compartilhe seu QR Code para começar a se conectar.';

  @override
  String get connectionsNoResultsTitle => 'Nenhuma pessoa encontrada';

  @override
  String get connectionsNoResultsBody => 'Tente outro nome ou código Bruci.';

  @override
  String get connectionsLoadErrorTitle =>
      'Não foi possível carregar as conexões';

  @override
  String get connectionsLoadErrorBody =>
      'Verifique sua conexão e tente novamente.';

  @override
  String get connectionsActionError =>
      'Não foi possível atualizar esta conexão. Tente novamente.';

  @override
  String get connectionsLoadMore => 'Carregar mais';

  @override
  String get connectionsRetry => 'Tentar novamente';

  @override
  String get connectionsCameraErrorTitle => 'Câmera indisponível';

  @override
  String get connectionsCameraErrorBody =>
      'Permita o acesso à câmera nas configurações para ler QR Codes.';

  @override
  String get connectionsInvalidQr =>
      'Este não é um código Bruci válido. Leia outro QR Code.';

  @override
  String get connectionsScanBody => 'Aponte a câmera para um QR Code Bruci.';

  @override
  String get connectionsQrBody =>
      'Mostre este QR Code para encontrarem seu perfil.';

  @override
  String get connectionsQrUnavailableTitle => 'Código indisponível';

  @override
  String get connectionsQrUnavailableBody =>
      'Conecte-se à internet e tente novamente.';

  @override
  String get connectionsCopyCode => 'Copiar código';

  @override
  String get connectionsCodeCopied => 'Código copiado.';

  @override
  String get connectionsShareCode => 'Compartilhar';

  @override
  String connectionsShareText(String code) {
    return 'Conecte-se comigo no Bruci usando o código $code';
  }

  @override
  String get connectionsUserFallbackName => 'Usuário';

  @override
  String get notificationsTitle => 'Notificações';

  @override
  String get notificationsEmptyTitle => 'Nenhuma notificação';

  @override
  String get notificationsEmptyBody => 'Suas notificações aparecerão aqui.';

  @override
  String get welcomeTagline =>
      'Está sempre farejando pessoas, animais, objetos e tudo o que importa para você.';

  @override
  String get authOrDivider => 'ou';

  @override
  String get emailHint => 'E-mail';

  @override
  String get passwordHint => 'Senha';

  @override
  String get continueWithEmail => 'Continuar com e-mail';

  @override
  String get validationInvalidEmail => 'Digite um e-mail válido';

  @override
  String get validationPasswordTooShort =>
      'A senha deve ter pelo menos 6 caracteres';

  @override
  String get welcomeTermsPrefix => 'Ao continuar, você concorda com nossos ';

  @override
  String get welcomeTermsAnd => ' e ';

  @override
  String get termsOfUse => 'Termos de Uso';

  @override
  String get privacyPolicy => 'Política de Privacidade';

  @override
  String get errorInvalidEmail => 'O endereço de e-mail não é válido.';

  @override
  String get errorInvalidCredentials => 'E-mail ou senha incorretos.';

  @override
  String get errorEmailAlreadyInUse =>
      'Este e-mail já está cadastrado. Tente entrar na sua conta.';

  @override
  String get errorWeakPassword =>
      'Escolha uma senha mais forte com pelo menos 8 caracteres.';

  @override
  String get errorTooManyRequests =>
      'Muitas tentativas. Aguarde um instante e tente novamente.';

  @override
  String get orTryWithEmail => 'Ou tente com seu e-mail';

  @override
  String get orTryWithEmailPrefix => 'Ou tente com seu ';

  @override
  String get orTryWithEmailHighlight => 'e-mail';

  @override
  String get emailAuthTitle => 'E-mail';

  @override
  String get emailAuthSignInTab => 'Entrar';

  @override
  String get emailAuthSignUpTab => 'Criar conta';

  @override
  String get emailPlaceholder => 'nome@exemplo.com';

  @override
  String get confirmPasswordHint => 'Confirmar senha';

  @override
  String get forgotPassword => 'Esqueci minha senha';

  @override
  String get passwordResetSent =>
      'Enviamos um link para redefinir sua senha por e-mail.';

  @override
  String get passwordRuleMinLength => 'Pelo menos 8 caracteres';

  @override
  String get passwordRuleUppercase => 'Pelo menos uma letra maiúscula';

  @override
  String get passwordRuleLowercase => 'Pelo menos uma letra minúscula';

  @override
  String get passwordRuleNumber => 'Pelo menos um número';

  @override
  String get validationPasswordRequirements =>
      'A senha precisa atender a todos os requisitos acima';

  @override
  String get validationPasswordMismatch => 'As senhas não coincidem';

  @override
  String get validationAcceptTerms =>
      'Aceite os Termos de Uso e a Política de Privacidade para continuar';

  @override
  String get emailAuthSignInAction => 'Entrar';

  @override
  String get emailAuthCreateAccount => 'Criar conta';

  @override
  String get verifyEmailTitle => 'Verifique seu e-mail';

  @override
  String verifyEmailBody(String email) {
    return 'Enviamos um link de verificação para $email. Abra o link na sua caixa de entrada e toque abaixo para continuar.';
  }

  @override
  String get verifyEmailCheckAction => 'Já verifiquei meu e-mail';

  @override
  String get verifyEmailResend => 'Reenviar e-mail de verificação';

  @override
  String verifyEmailResendCooldown(int seconds) {
    return 'Reenviar em ${seconds}s';
  }

  @override
  String get verifyEmailResent =>
      'E-mail de verificação reenviado. Confira sua caixa de entrada e spam.';

  @override
  String get verifyEmailNotYet =>
      'Seu e-mail ainda não foi verificado. Abra o link enviado e tente novamente.';

  @override
  String get verifyEmailUseAnother => 'Usar outra conta';

  @override
  String get placeCategory => 'Categoria';

  @override
  String get placeCategoryHome => 'Casa';

  @override
  String get placeCategorySchool => 'Escola';

  @override
  String get placeCategoryWork => 'Trabalho';

  @override
  String get placeCategoryGym => 'Academia';

  @override
  String get placeCategoryCollege => 'Faculdade';

  @override
  String get placeCategoryOther => 'Outro';

  @override
  String get placeScheduleHeader => 'Dias e horários (opcional)';

  @override
  String get placeScheduleToggle => 'Limitar dias e horários';

  @override
  String get placeScheduleStart => 'Início';

  @override
  String get placeScheduleEnd => 'Fim';

  @override
  String get placeScheduleAlways => 'Todos os dias, o dia todo';

  @override
  String get placeMemberNotSharing => 'Localização pausada';

  @override
  String get mapTypeAutomatic => 'Automático';

  @override
  String get tempPinTitle => 'Local selecionado';

  @override
  String get tempPinSavePlace => 'Salvar local';

  @override
  String get tempPinRoute => 'Rota';

  @override
  String routeStaleWarning(String time) {
    return 'Esta posição está desatualizada (atualizada $time). A rota vai até a última localização conhecida.';
  }

  @override
  String get searchAddressesSection => 'Endereços e lugares';

  @override
  String get locationNotShared => 'Localização não compartilhada';

  @override
  String lastUpdateAt(String time) {
    return 'Última atualização $time';
  }

  @override
  String get locationPrivacyTitle => 'Quem vê minha localização';

  @override
  String get locationPrivacyBody =>
      'Escolha, pessoa a pessoa, o que cada conexão enxerga. Vale mesmo quando vocês estão no mesmo grupo.';

  @override
  String get sharingLevelExact => 'Exata';

  @override
  String get sharingLevelApproximate => 'Aproximada';

  @override
  String get sharingLevelNone => 'Não compartilhar';

  @override
  String get sharingLevelApproximateHint =>
      'Mostra só a região (cerca de 1 km), sem endereço nem lugar.';

  @override
  String get sharingDefaultLevel => 'Demais pessoas';

  @override
  String get sharingTemporaryHeader => 'Compartilhar por um tempo';

  @override
  String get sharingTemporaryBody =>
      'Liga o compartilhamento em todos os grupos e volta ao que estava quando o tempo acabar.';

  @override
  String get sharingFor1h => 'Compartilhar por 1 hora';

  @override
  String get sharingFor8h => 'Compartilhar por 8 horas';

  @override
  String get sharingStopNow => 'Parar agora';

  @override
  String sharingTemporaryUntil(String time) {
    return 'Compartilhando até $time';
  }

  @override
  String get sharingConnectionsHeader => 'Conexões';

  @override
  String get locationPrivacyEmpty => 'Você ainda não tem conexões.';

  @override
  String get errorInviteInvalid => 'Este link de convite não é válido.';

  @override
  String get errorInviteExpired =>
      'Este link de convite expirou. Peça um novo.';

  @override
  String get errorInviteRevoked => 'Este link de convite foi cancelado.';

  @override
  String get errorGroupUnavailable =>
      'Este grupo não está disponível no momento.';

  @override
  String get errorRequestRejected =>
      'Seu pedido foi recusado. Tente de novo mais tarde.';

  @override
  String get inviteByLink => 'Convidar por link';

  @override
  String get inviteByLinkBody =>
      'Quem tem o link pode pedir para entrar. Um membro precisa aprovar antes.';

  @override
  String get inviteCreateLink => 'Criar link';

  @override
  String get inviteLinkReady => 'Link pronto';

  @override
  String get inviteLinkOnce =>
      'Copie ou compartilhe agora: por segurança ele aparece só uma vez.';

  @override
  String get inviteLinkCopied => 'Link copiado';

  @override
  String inviteShareText(String link) {
    return 'Entre no meu grupo no Bruci: $link';
  }

  @override
  String get inviteActiveHeader => 'Links ativos';

  @override
  String inviteExpiresAt(String date) {
    return 'Expira $date';
  }

  @override
  String get inviteRevoke => 'Revogar';

  @override
  String get inviteRevoked => 'Link revogado';

  @override
  String get inviteExpired => 'Expirado';

  @override
  String get joinRequestsHeader => 'Pedidos para entrar';

  @override
  String get joinRequestApprove => 'Aprovar';

  @override
  String get joinRequestReject => 'Recusar';

  @override
  String joinRequestApproved(String name) {
    return '$name entrou no grupo';
  }

  @override
  String get joinRequestRejected => 'Pedido recusado';

  @override
  String get joinWithInvite => 'Entrar com um convite';

  @override
  String get joinPasteHint => 'Cole o link do convite';

  @override
  String get joinScanQr => 'Ler QR code';

  @override
  String get joinCheck => 'Verificar convite';

  @override
  String joinPreviewMembers(int count, String inviter) {
    return '$count membros · convite de $inviter';
  }

  @override
  String get joinAsk => 'Pedir para entrar';

  @override
  String get joinSent => 'Pedido enviado. Um membro precisa aprová-lo.';

  @override
  String get joinPending => 'Aguardando aprovação';

  @override
  String get joinCancelRequest => 'Cancelar pedido';

  @override
  String get joinAlreadyMember => 'Você já está neste grupo.';

  @override
  String get joinGroupFull => 'Este grupo está cheio no momento.';

  @override
  String get joinNoSharingNote => 'Você não compartilha nada até escolher.';

  @override
  String get placeVisibilityHeader => 'Visível para';

  @override
  String get placeVisibilityOnlyMe => 'Somente eu';

  @override
  String placeVisibilityShared(int count) {
    return 'Compartilhado com $count grupo(s)';
  }

  @override
  String placeSharedWith(String groups) {
    return 'Compartilhado com $groups';
  }

  @override
  String get myPlaces => 'Meus lugares';

  @override
  String get myPlacesHeader => 'Seus lugares';

  @override
  String get myPlacesEmpty =>
      'Você não tem lugares salvos. Eles ficam privados até você compartilhar.';

  @override
  String placesSharedWithMeHeader(String group) {
    return 'Compartilhados em $group';
  }

  @override
  String get channelRequests => 'Pedidos';

  @override
  String get arrivedSafe => 'Cheguei bem';

  @override
  String get arrivedSafeSent => 'Seus grupos foram avisados';

  @override
  String get errorNotGroupAdmin =>
      'Só quem paga este grupo Plus pode fazer isso.';

  @override
  String get errorPurchaseFailed =>
      'Não foi possível concluir a compra. Tente novamente.';

  @override
  String get errorBillingUnavailable =>
      'As compras não estão disponíveis no momento.';

  @override
  String get plusTitle => 'Grupo Plus';

  @override
  String get plusMakeTitle => 'Tornar este grupo Plus';

  @override
  String get plusUpgradeTitle => 'Ampliar este grupo';

  @override
  String get plusDefaultName => 'Grupo Família';

  @override
  String get plusCommonGroupBody =>
      'Um grupo comum é grátis e não tem administrador. Um grupo Plus tem um titular que paga e gerencia os integrantes.';

  @override
  String get plusPayerNote =>
      'Você passa a ser o único administrador: adiciona e remove integrantes. Qualquer um pode sair por conta própria. O plano cobre todos do grupo.';

  @override
  String get plusBenefitAdmin => 'Um administrador controla quem está no grupo';

  @override
  String get plusBenefitLink =>
      'Links de convite adicionam as pessoas na hora, sem etapa de aprovação';

  @override
  String plusTierPeople(int count) {
    return 'Até $count pessoas';
  }

  @override
  String plusPricePerMonth(String price) {
    return '$price por mês';
  }

  @override
  String get plusSubscribe => 'Assinar';

  @override
  String get plusConfirming => 'Confirmando sua compra…';

  @override
  String get plusConfirmed => 'Pronto! Seu grupo agora é Plus.';

  @override
  String get plusPending =>
      'Compra feita. Ainda está sendo confirmada e o grupo será atualizado sozinho em instantes.';

  @override
  String get plusRestore => 'Restaurar compras';

  @override
  String get plusRestored => 'Compras restauradas';

  @override
  String get plusManage => 'Gerenciar assinatura';

  @override
  String get plusUnavailable =>
      'As compras não estão disponíveis nesta versão do app.';

  @override
  String get plusNoLargerPlan =>
      'Este grupo já está no maior plano (100 pessoas).';

  @override
  String get plusAskPayer =>
      'Só quem paga este grupo pode adicionar pessoas ou mudar o plano. Fale com essa pessoa.';

  @override
  String plusGroupSummary(int count, String date) {
    return 'Até $count pessoas · pago até $date';
  }

  @override
  String plusBillingIssue(String date) {
    return 'Não conseguimos renovar a assinatura. O grupo continua ativo até $date; depois fica oculto e, mais adiante, é excluído.';
  }

  @override
  String plusCancelledUntil(String date) {
    return 'Assinatura cancelada. O grupo continua ativo até $date.';
  }

  @override
  String get groupCreatePlus => 'Grupo Plus';

  @override
  String get groupCreatePlusBody =>
      'Pago. Você administra e escolhe quantas pessoas cabem.';

  @override
  String get groupCreatePlusFailed =>
      'O grupo foi criado como comum porque a compra não foi concluída. Você pode torná-lo Plus depois, na página do grupo.';

  @override
  String get subscriptionsTitle => 'Assinaturas Plus';

  @override
  String get subscriptionsEmpty => 'Você não paga nenhum grupo Plus.';

  @override
  String subscriptionActive(int count, String date) {
    return 'Ativo · até $count pessoas · pago até $date';
  }

  @override
  String subscriptionInactive(String date) {
    return 'Oculto até o pagamento ser regularizado. Excluído em $date se nada mudar.';
  }

  @override
  String get subscriptionDeleted => 'Excluído';

  @override
  String get subscriptionUnnamed => 'Grupo Plus';

  @override
  String joinJoined(String group) {
    return 'Você entrou em $group';
  }

  @override
  String get joinAutoNote =>
      'Este é um grupo Plus: o link adiciona você na hora.';

  @override
  String get historyPlusTitle => 'O histórico é um recurso Plus';

  @override
  String get historyPlusBody =>
      'Grupos Plus guardam os últimos 30 dias de histórico de localização e mostram relatórios de deslocamento. Pontos mais antigos são apagados automaticamente.';

  @override
  String get historyPlusAction => 'Ver opções do Plus';

  @override
  String get historyUnavailable =>
      'O histórico não está disponível para esta pessoa. Ela não compartilha a localização exata com você.';

  @override
  String get historyRetentionNote =>
      'O histórico guarda até 30 dias. Lacunas significam que o aparelho ficou sem sinal ou o compartilhamento estava pausado.';

  @override
  String historyDaySummary(String distance, String moving, int places) {
    return '$distance percorridos · $moving em movimento · $places lugares salvos';
  }

  @override
  String get historyPeriodButton => 'Resumo dos últimos dias';

  @override
  String get historyPeriodTitle => 'Relatório de deslocamento';

  @override
  String historyPeriodDays(int days) {
    return 'Últimos $days dias';
  }

  @override
  String get historyReportDistance => 'Distância';

  @override
  String get historyReportMoving => 'Tempo em movimento';

  @override
  String get historyReportStill => 'Tempo parado';

  @override
  String get historyReportTrips => 'Trajetos';

  @override
  String get historyReportTopSpeed => 'Velocidade máxima';

  @override
  String get historyReportPlaces => 'Lugares salvos visitados';

  @override
  String historyReportOtherStops(int count) {
    return 'Outras paradas: $count';
  }

  @override
  String historyReportVisits(int count, String duration) {
    return '$count visitas · $duration';
  }

  @override
  String get historyReportEmpty => 'Nada registrado neste período.';

  @override
  String get historyReportDisclaimer =>
      'Baseado apenas no que foi registrado; pode não mostrar tudo.';

  @override
  String get historyDeleteMine => 'Apagar meu histórico';

  @override
  String get historyDeleteBody =>
      'Isso apaga todo o seu histórico registrado neste grupo. Não é possível desfazer.';

  @override
  String get historyDeleted => 'Histórico apagado';

  @override
  String get errorTripNeedsSharing =>
      'Ative o compartilhamento de localização em um grupo Plus para usar o Modo Destino.';

  @override
  String notifDestDeparted(String name, String place) {
    return '$name saiu para $place';
  }

  @override
  String notifDestArrived(String name, String place) {
    return '$name chegou em $place';
  }

  @override
  String notifDestEnded(String name, String place) {
    return '$name encerrou a viagem para $place';
  }

  @override
  String get tripTitle => 'Modo Destino';

  @override
  String get tripIntro =>
      'Escolha para onde vai. As pessoas dos grupos Plus que você escolher são avisadas quando você sair e quando chegar. Só usa sua localização enquanto estiver ligado, e você pode encerrar quando quiser.';

  @override
  String get tripDestination => 'Destino';

  @override
  String get tripPickPlace => 'Lugar salvo';

  @override
  String get tripSearchHint => 'Buscar um endereço';

  @override
  String get tripNoResults => 'Nenhum endereço encontrado.';

  @override
  String get tripNotify => 'Quem é avisado';

  @override
  String get tripStart => 'Iniciar viagem';

  @override
  String get tripEnd => 'Encerrar viagem';

  @override
  String get tripStarted => 'Viagem iniciada';

  @override
  String get tripEnded => 'Viagem encerrada';

  @override
  String tripActiveTitle(String place) {
    return 'A caminho de $place';
  }

  @override
  String get tripActiveWaiting =>
      'Aguardando você sair. As pessoas são avisadas quando você sair.';

  @override
  String get tripActiveMoving =>
      'A caminho. As pessoas são avisadas quando você chegar.';

  @override
  String get tripNoEligible =>
      'O Modo Destino precisa de um grupo Plus com o seu compartilhamento de localização ligado.';

  @override
  String get tripNote =>
      'A chegada é detectada pela sua localização e pode atrasar ou falhar se o sinal for ruim. Não é um alerta de emergência.';

  @override
  String get tripOpen => 'Modo Destino';

  @override
  String tripOpenActive(String place) {
    return 'Em viagem para $place';
  }

  @override
  String get followAsk => 'Acompanhar viagem';

  @override
  String get followRequested => 'Pedido enviado · cancelar';

  @override
  String get followFollowing => 'Acompanhando · parar';

  @override
  String followSent(String name) {
    return 'Pedido enviado para $name. Ela precisa aceitar.';
  }

  @override
  String get followSectionTitle => 'Acompanhar minha viagem';

  @override
  String followIncoming(String name) {
    return '$name quer acompanhar sua viagem';
  }

  @override
  String get followIncomingBody =>
      'Se você aceitar, a pessoa vê sua localização exata por 4 horas, mesmo que você a tenha restringido. Você pode encerrar quando quiser.';

  @override
  String get followAccept => 'Aceitar';

  @override
  String get followDecline => 'Recusar';

  @override
  String followGranted(String name, String time) {
    return '$name está acompanhando você até $time';
  }

  @override
  String get followStop => 'Encerrar';

  @override
  String get followEnded => 'Acompanhamento encerrado';

  @override
  String get followAccepted => 'Aceito por 4 horas';

  @override
  String notifDestStopped(String name, String place) {
    return '$name está parado(a) há um tempo no caminho para $place';
  }

  @override
  String get scheduleOpen => 'Agenda de compartilhamento';

  @override
  String get scheduleIntro =>
      'Compartilhe sua localização com este grupo só nos dias e horários escolhidos. Fora deles ela fica desligada. Funciona neste aparelho, então o app precisa estar em execução para virar no horário certo.';

  @override
  String get scheduleToggle => 'Usar agenda';

  @override
  String scheduleStart(String time) {
    return 'Das $time';
  }

  @override
  String scheduleEnd(String time) {
    return 'Até $time';
  }

  @override
  String get scheduleOvernight => 'Termina no dia seguinte';

  @override
  String get scheduleSave => 'Salvar agenda';

  @override
  String get scheduleSaved => 'Agenda salva';

  @override
  String get scheduleRemove => 'Remover agenda';

  @override
  String get scheduleRemoved => 'Agenda removida';

  @override
  String get scheduleNeedsPlus =>
      'A agenda é um recurso Plus. Fica pausada enquanto este grupo não estiver com o Plus ativo.';

  @override
  String get scheduleSummary => 'Compartilhando por agenda';

  @override
  String get leavePlusPayerBody =>
      'Se você sair, este grupo Plus é encerrado: fica inativo para todos agora e é apagado no prazo de retenção de sempre. Não é possível transferir a titularidade. Sair NÃO cancela sua assinatura na loja; cancele lá para parar as cobranças.';

  @override
  String get leavePlusPayerManage => 'Gerenciar assinatura';

  @override
  String subscriptionEnded(String date) {
    return 'Encerrado porque você saiu · apagado em $date';
  }

  @override
  String get plusBenefitHistory =>
      'Histórico de localização de 30 dias e relatórios de deslocamento';

  @override
  String get plusBenefitTrips =>
      'Modo Destino, acompanhar viagem (com o aceite da pessoa), aviso de atraso e aviso de parada longa';

  @override
  String get plusBenefitSchedule =>
      'Agenda recorrente de compartilhamento por dia e horário';

  @override
  String notifDestDelayed(String name, String place) {
    return '$name ainda não chegou em $place';
  }

  @override
  String get tripExpectedLabel => 'Previsão de chegada (opcional)';

  @override
  String get tripExpectedNone => 'Sem previsão';

  @override
  String tripExpectedMinutes(int count) {
    return '$count min';
  }

  @override
  String tripExpectedHours(int count) {
    return '$count h';
  }

  @override
  String get tripExpectedNote =>
      'Se você não tiver chegado até lá, as pessoas avisadas recebem um aviso neutro. Só funciona com este aparelho ligado.';

  @override
  String tripExpectedAt(String time) {
    return 'Previsto para $time';
  }

  @override
  String get searchConnectionsSection => 'Conexões';

  @override
  String get searchConnectionNotInGroup => 'Fora deste grupo';

  @override
  String get placePhotoRemove => 'Remover foto';

  @override
  String get placePhotoLabel => 'Foto do local';
}
