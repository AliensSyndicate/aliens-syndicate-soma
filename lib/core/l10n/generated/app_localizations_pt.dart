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
  String get createCircleTitle => 'Dê um nome ao seu grupo';

  @override
  String get createCircleSubtitle =>
      'Por exemplo: Família, Amigos ou Colegas de casa.';

  @override
  String get circleNameHint => 'Nome do grupo';

  @override
  String get validationCircleNameRequired => 'Digite um nome para o grupo';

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
  String get tabFeed => 'Feed';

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
  String get feedEmptyTitle => 'Aqui aparecerão os check-ins dos seus seguidos';

  @override
  String get feedReact => 'Reagir';

  @override
  String get feedLike => 'Curtir';

  @override
  String get feedComment => 'Comentar';

  @override
  String get feedOpenRastro => 'Abrir rastro';

  @override
  String get feedRoute => 'Traçar rota';

  @override
  String get feedReactionYou => 'Você reagiu';

  @override
  String feedReactionYouAndOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Você e mais $count pessoas',
      one: 'Você e mais 1 pessoa',
    );
    return '$_temp0';
  }

  @override
  String feedReactionOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pessoas reagiram',
      one: '1 pessoa reagiu',
    );
    return '$_temp0';
  }

  @override
  String feedCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentários',
      one: '1 comentário',
    );
    return '$_temp0';
  }

  @override
  String feedDistanceFromYou(String distance) {
    return '$distance de você';
  }

  @override
  String get commentsTitle => 'Comentários';

  @override
  String get commentsEmpty => 'Seja o primeiro a comentar.';

  @override
  String get commentHint => 'Escreva um comentário...';

  @override
  String get commentReply => 'Responder';

  @override
  String commentReplyingTo(String name) {
    return 'Respondendo a $name';
  }

  @override
  String get commentSend => 'Enviar';

  @override
  String notifCommentReply(String name) {
    return '$name respondeu seu comentário';
  }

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
  String get circlesTitle => 'Seus grupos';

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
  String get createCircle => 'Criar um grupo';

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
  String circleSettingsHeader(String circle) {
    return 'Configurações do grupo · $circle';
  }

  @override
  String get universalSettingsHeader => 'Configurações gerais';

  @override
  String get circleManagement => 'Gerenciar grupo';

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
  String get circleName => 'Nome do grupo';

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
  String get leaveCircle => 'Sair do grupo';

  @override
  String leaveCircleTitle(String circle) {
    return 'Sair de $circle?';
  }

  @override
  String get leaveCircleBody =>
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
  String get rastroTitle => 'Rastro';

  @override
  String get rastroFeedHeaderTitle => 'Check-ins';

  @override
  String get rastroYourSlot => 'Seu rastro';

  @override
  String get rastroAddTooltip => 'Criar rastro';

  @override
  String get rastroViewOwnOption => 'Ver meu rastro';

  @override
  String get rastroRecordNewOption => 'Gravar novo rastro';

  @override
  String get rastroRecordTitle => 'Novo rastro';

  @override
  String get rastroRecordHint => 'Vídeo sem áudio em loop · 3 a 5 segundos';

  @override
  String get rastroDurationTooShort => 'Grave pelo menos 3 segundos.';

  @override
  String get rastroDurationTooLong => 'O vídeo deve ter no máximo 5 segundos.';

  @override
  String get rastroHoldToRecord => 'Segure para gravar (3 a 5 s)';

  @override
  String get rastroStopRecording => 'Parar gravação';

  @override
  String get rastroPublish => 'Publicar';

  @override
  String get rastroSelectGroupTitle => 'Escolher grupo';

  @override
  String get rastroRetake => 'Gravar de novo';

  @override
  String get rastroCompressing => 'Otimizando vídeo...';

  @override
  String get rastroCompressionFailed =>
      'Não foi possível comprimir o vídeo. Tente novamente.';

  @override
  String get rastroUploading => 'Enviando rastro...';

  @override
  String get rastroPublished => 'Rastro publicado por 24h';

  @override
  String get rastroDeleted => 'Rastro excluído';

  @override
  String get rastroDeleteConfirmTitle => 'Excluir rastro?';

  @override
  String get rastroDeleteConfirmBody =>
      'Ele será removido imediatamente para todo o grupo.';

  @override
  String get rastroExpiresBadge => '24h · Sem áudio';

  @override
  String get rastroCameraUnavailable =>
      'Câmera indisponível neste dispositivo.';

  @override
  String get rastroSwipeHint => 'Deslize para cima ou para baixo';

  @override
  String get rastroVideoUnavailable => 'Vídeo indisponível no momento.';

  @override
  String get rastroOptions => 'Opções';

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
  String get checkInSheetTitle => 'Fazer check-in';

  @override
  String get checkInSearchHint => 'Buscar lugares ou endereços';

  @override
  String get checkInNearbyPlaces => 'Lugares próximos';

  @override
  String get checkInCurrentLocation => 'Localização atual';

  @override
  String get checkInCustomPlaceAction => 'Usar nome personalizado';

  @override
  String get checkInCustomPlaceHint => 'Nome do lugar (ex.: Café da esquina)';

  @override
  String get checkInLocationError =>
      'Não foi possível obter sua localização atual.';

  @override
  String get checkInNoPlacesFound =>
      'Nenhum lugar encontrado. Você pode usar um nome personalizado.';

  @override
  String get checkInCommentHint => 'Adicione um comentário (opcional)';

  @override
  String get checkInAddPhoto => 'Foto';

  @override
  String get checkInAddRastro => 'Rastro';

  @override
  String get checkInRastroAttached => 'Rastro anexado';

  @override
  String get checkInShareWith => 'Compartilhar com';

  @override
  String get checkInPublish => 'Publicar check-in';

  @override
  String get checkInPublishing => 'Publicando...';

  @override
  String get checkInViewOnMap => 'Ver no mapa';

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
  String get rastroCommentHint => 'Adicione um comentário';

  @override
  String get notifPublishingCheckInTitle => 'Publicando check-in';

  @override
  String get notifPublishingRastroTitle => 'Publicando rastro';

  @override
  String get notifPublishingBody => 'Sua publicação está sendo gerada...';

  @override
  String get notifCheckInPublishedTitle => 'Check-in publicado';

  @override
  String get notifCheckInPublishedBody => 'Seu check-in já está no feed.';

  @override
  String get notifRastroPublishedTitle => 'Rastro publicado';

  @override
  String get notifRastroPublishedBody => 'Seu rastro já está no feed.';

  @override
  String get notifPublishFailedTitle => 'Falha na publicação';
}
