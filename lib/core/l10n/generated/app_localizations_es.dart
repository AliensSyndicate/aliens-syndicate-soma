// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Bruci';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionContinue => 'Continuar';

  @override
  String get actionCreate => 'Crear';

  @override
  String get actionDelete => 'Eliminar';

  @override
  String get actionDone => 'Hecho';

  @override
  String get actionNotNow => 'Ahora no';

  @override
  String get actionOk => 'Aceptar';

  @override
  String get actionRemove => 'Quitar';

  @override
  String get actionRetry => 'Reintentar';

  @override
  String get actionSave => 'Guardar';

  @override
  String get actionSkip => 'Omitir';

  @override
  String get actionSubmit => 'Enviar';

  @override
  String get welcomeSlide1Title => 'Cerca de quienes importan';

  @override
  String get welcomeSlide1Body =>
      'Ve a tu grupo en un mapa privado y en tiempo real.';

  @override
  String get welcomeSlide2Title => 'Entérate de cuándo llegan';

  @override
  String get welcomeSlide2Body =>
      'Recibe un aviso cuando alguien llega a un lugar guardado o sale de él.';

  @override
  String get welcomeSlide3Title => 'Avisa que estás bien';

  @override
  String get welcomeSlide3Body =>
      'Haz check-in con un toque para que tu grupo sepa que estás bien.';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get continueWithApple => 'Continuar con Apple';

  @override
  String get welcomeTerms =>
      'Al continuar, aceptas las Condiciones de uso y la Política de privacidad.';

  @override
  String get onboardingNameTitle => '¿Cómo te llamas?';

  @override
  String get onboardingNameSubtitle => 'Tu grupo verá este nombre en el mapa.';

  @override
  String get firstName => 'Nombre';

  @override
  String get lastName => 'Apellidos';

  @override
  String get validationFirstNameRequired => 'Introduce tu nombre';

  @override
  String get onboardingPhotoTitle => 'Añade una foto de perfil';

  @override
  String get onboardingPhotoSubtitle =>
      'Con una foto, tu grupo te encuentra fácilmente en el mapa.';

  @override
  String get addPhoto => 'Añadir foto';

  @override
  String get changePhoto => 'Cambiar foto';

  @override
  String get takePhoto => 'Hacer foto';

  @override
  String get chooseFromLibrary => 'Elegir de la galería';

  @override
  String get createCircleTitle => 'Ponle nombre a tu grupo';

  @override
  String get createCircleSubtitle =>
      'Por ejemplo: Familia, Amigos o Compañeros de piso.';

  @override
  String get circleNameHint => 'Nombre del grupo';

  @override
  String get validationCircleNameRequired =>
      'Introduce un nombre para el grupo';

  @override
  String get permissionLocationTitle => 'Permitir acceso a la ubicación';

  @override
  String get permissionLocationBody =>
      'Para que esta función opere por completo, es necesario permitir el acceso total (\"Siempre\") a tu ubicación para que tu grupo vea dónde estás y reciba avisos incluso con la app cerrada.';

  @override
  String get allowLocation => 'Permitir ubicación';

  @override
  String get permissionLocationDenied =>
      'El acceso a la ubicación está desactivado. Activa el acceso completo en los Ajustes del dispositivo para continuar.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get permissionNotificationsTitle => 'Permitir notificaciones';

  @override
  String get permissionNotificationsBody =>
      'Para recibir avisos de llegada, salida, check-in y batería baja, es necesario permitir el envío completo de notificaciones en tu dispositivo.';

  @override
  String get allowNotifications => 'Permitir notificaciones';

  @override
  String get permissionNotificationsDenied =>
      'Las notificaciones están desactivadas. Actívalas en los Ajustes del dispositivo para recibir avisos.';

  @override
  String get permissionCameraTitle => 'Permitir uso de la cámara';

  @override
  String get permissionCameraBody =>
      'Para usar esta función, es necesario permitir el acceso completo a la cámara de tu dispositivo.';

  @override
  String get allowCamera => 'Permitir cámara';

  @override
  String get permissionCameraDenied =>
      'El acceso a la cámara está desactivado. Actívalo en los Ajustes del dispositivo para continuar.';

  @override
  String get permissionPhotosTitle => 'Permitir acceso a las fotos';

  @override
  String get permissionPhotosBody =>
      'Para elegir una imagen de tu galería, es necesario permitir el acceso a las fotos de tu dispositivo.';

  @override
  String get allowPhotos => 'Permitir fotos';

  @override
  String get permissionPhotosDenied =>
      'El acceso a las fotos está desactivado. Actívalo en los Ajustes del dispositivo para continuar.';

  @override
  String get tabHome => 'Inicio';

  @override
  String get tabLocation => 'Ubicación';

  @override
  String get tabFeed => 'Feed';

  @override
  String get tabGroups => 'Grupos';

  @override
  String get tabSearch => 'Buscar';

  @override
  String get tabConnections => 'Conexiones';

  @override
  String get tabProfile => 'Perfil';

  @override
  String get comingSoonTitle => 'Próximamente';

  @override
  String get comingSoonBody =>
      'Esta área está en construcción y llegará en una próxima actualización.';

  @override
  String get feedEmptyTitle =>
      'Aquí aparecerán los check-ins de las personas que sigues';

  @override
  String get feedReact => 'Reaccionar';

  @override
  String get feedLike => 'Me gusta';

  @override
  String get feedComment => 'Comentar';

  @override
  String get feedOpenRastro => 'Abrir rastro';

  @override
  String get feedRoute => 'Cómo llegar';

  @override
  String get feedReactionYou => 'Reaccionaste';

  @override
  String feedReactionYouAndOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tú y $count personas más',
      one: 'Tú y 1 persona más',
    );
    return '$_temp0';
  }

  @override
  String feedReactionOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas reaccionaron',
      one: '1 persona reaccionó',
    );
    return '$_temp0';
  }

  @override
  String feedCommentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comentarios',
      one: '1 comentario',
    );
    return '$_temp0';
  }

  @override
  String feedDistanceFromYou(String distance) {
    return 'a $distance de ti';
  }

  @override
  String get commentsTitle => 'Comentarios';

  @override
  String get commentsEmpty => 'Sé el primero en comentar.';

  @override
  String get commentHint => 'Escribe un comentario...';

  @override
  String get commentReply => 'Responder';

  @override
  String commentReplyingTo(String name) {
    return 'Respondiendo a $name';
  }

  @override
  String get commentSend => 'Enviar';

  @override
  String notifCommentReply(String name) {
    return '$name respondió a tu comentario';
  }

  @override
  String get settings => 'Ajustes';

  @override
  String get mapType => 'Tipo de mapa';

  @override
  String get mapTypeStandard => 'Estándar';

  @override
  String get mapTypeSatellite => 'Satélite';

  @override
  String get mapAttribution => '© Mapbox © colaboradores de OpenStreetMap';

  @override
  String get recenter => 'Centrar';

  @override
  String get checkIn => 'Check-in';

  @override
  String get checkInSent => 'Check-in enviado a tu grupo';

  @override
  String get checkInFailed => 'Tu ubicación aún no está disponible';

  @override
  String get sheetPeople => 'Personas';

  @override
  String get sheetPlaces => 'Lugares';

  @override
  String get addMember => 'Añadir un miembro nuevo';

  @override
  String get addPlace => 'Añadir un lugar nuevo';

  @override
  String get placesEmptyHint =>
      'Guarda lugares como casa, colegio o trabajo para recibir avisos de llegada y salida.';

  @override
  String get circlesTitle => 'Tus grupos';

  @override
  String membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miembros',
      one: '1 miembro',
    );
    return '$_temp0';
  }

  @override
  String get createCircle => 'Crear un grupo';

  @override
  String memberYou(String name) {
    return '$name (tú)';
  }

  @override
  String atPlace(String place) {
    return 'En $place';
  }

  @override
  String locationCoordinates(String coordinates) {
    return 'Cerca de $coordinates';
  }

  @override
  String sinceTime(String time) {
    return 'Desde las $time';
  }

  @override
  String updatedAgo(String ago) {
    return 'Actualizado $ago';
  }

  @override
  String get locationSharingPaused => 'Ubicación compartida en pausa';

  @override
  String get locationUnavailable => 'Ubicación no disponible';

  @override
  String get locationUnavailableHint =>
      'Esperando a que este móvil comparta su ubicación';

  @override
  String get history => 'Historial';

  @override
  String get directions => 'Cómo llegar';

  @override
  String get timeNow => 'ahora mismo';

  @override
  String minutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count min',
      one: 'hace 1 min',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count h',
      one: 'hace 1 h',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hace $count días',
      one: 'hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String get today => 'Hoy';

  @override
  String get yesterday => 'Ayer';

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
    return '$value pies';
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
  String get placeName => 'Nombre del lugar';

  @override
  String get placeNameHint => 'Casa, Colegio, Trabajo…';

  @override
  String get placeAddress => 'Dirección';

  @override
  String get searchAddressHint => 'Buscar una dirección';

  @override
  String get addressNotFound => 'No se ha encontrado ninguna dirección';

  @override
  String get placeMapHint =>
      'Mueve el mapa para dejar el marcador en el centro del lugar.';

  @override
  String get placeRadius => 'Radio';

  @override
  String get validationPlaceNameRequired => 'Introduce un nombre para el lugar';

  @override
  String get validationPlaceLocationRequired =>
      'Elige en el mapa dónde está el lugar';

  @override
  String get placeAlertsHeader => 'Avisos de lugar';

  @override
  String get placeAlertsNoMembers =>
      'Invita a personas a tu grupo para recibir avisos sobre ellas.';

  @override
  String get alertArrives => 'Llega';

  @override
  String get alertLeaves => 'Sale';

  @override
  String get deletePlaceTitle => '¿Eliminar lugar?';

  @override
  String deletePlaceBody(String place) {
    return '$place y sus avisos se eliminarán para todo el grupo.';
  }

  @override
  String historyTitle(String name) {
    return 'Historial de $name';
  }

  @override
  String get historyEmptyTitle => 'No hay historial este día';

  @override
  String get historyEmptyBody =>
      'Los lugares y trayectos aparecen aquí cuando se comparte la ubicación.';

  @override
  String tripSummary(String distance, String duration) {
    return 'Trayecto · $distance · $duration';
  }

  @override
  String topSpeed(String speed) {
    return 'Velocidad máxima $speed';
  }

  @override
  String get distanceLabel => 'Distancia';

  @override
  String get topSpeedLabel => 'Vel. máxima';

  @override
  String get validationNameRequired => 'Introduce un nombre';

  @override
  String circleSettingsHeader(String circle) {
    return 'Ajustes del grupo · $circle';
  }

  @override
  String get universalSettingsHeader => 'Ajustes generales';

  @override
  String get circleManagement => 'Gestionar grupo';

  @override
  String get smartNotifications => 'Notificaciones inteligentes';

  @override
  String get locationSharing => 'Compartir ubicación';

  @override
  String get account => 'Cuenta';

  @override
  String get distanceUnits => 'Unidades de distancia';

  @override
  String get unitsAutomatic => 'Automático';

  @override
  String get unitsImperial => 'Millas';

  @override
  String get unitsMetric => 'Kilómetros';

  @override
  String get privacySecurity => 'Privacidad y seguridad';

  @override
  String get about => 'Información';

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get signOutConfirmTitle => '¿Cerrar sesión?';

  @override
  String get signOutConfirmBody =>
      'Tu grupo seguirá viendo tu última ubicación hasta que vuelvas a iniciar sesión.';

  @override
  String get accountDetails => 'Datos de la cuenta';

  @override
  String get email => 'Correo electrónico';

  @override
  String get signInMethod => 'Método de inicio de sesión';

  @override
  String get providerGoogle => 'Google';

  @override
  String get providerApple => 'Apple';

  @override
  String get providerUnknown => 'Desconocido';

  @override
  String get savedConfirmation => 'Guardado';

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountBody =>
      'Saldrás de todos tus grupos y se borrarán tus datos. No se puede deshacer.';

  @override
  String get circleName => 'Nombre del grupo';

  @override
  String membersHeader(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miembros',
      one: '1 miembro',
    );
    return '$_temp0';
  }

  @override
  String get leaveCircle => 'Salir del grupo';

  @override
  String leaveCircleTitle(String circle) {
    return '¿Salir de $circle?';
  }

  @override
  String get leaveCircleBody =>
      'Dejarás de compartir tu ubicación con este grupo.';

  @override
  String get locationSharingBody =>
      'Elige qué grupos pueden ver tu ubicación. Si lo desactivas, el grupo verá que tu ubicación está en pausa.';

  @override
  String get sharingToastOn => 'Ubicación compartida activada';

  @override
  String get sharingToastOff => 'Ubicación compartida desactivada';

  @override
  String get sharingOn => 'Ubicación compartida';

  @override
  String get sharingOff => 'Ubicación no compartida';

  @override
  String get sharingPauseTooltip => 'Pausar el uso compartido de ubicación';

  @override
  String get sharingResumeTooltip => 'Reanudar el uso compartido de ubicación';

  @override
  String get alertsOn => 'Avisos activados';

  @override
  String get alertsOff => 'Avisos desactivados';

  @override
  String get otherAlertsHeader => 'Otros avisos';

  @override
  String get lowBatteryAlerts => 'Batería baja';

  @override
  String get lowBatteryAlertsBody =>
      'Cuando la batería del móvil de alguien baje al 10 %';

  @override
  String get checkInAlerts => 'Check-ins';

  @override
  String get checkInAlertsBody => 'Cuando alguien haga check-in';

  @override
  String get permissionsHeader => 'Permisos';

  @override
  String get locationPermission => 'Ubicación';

  @override
  String get notificationPermission => 'Notificaciones';

  @override
  String get notificationPermissionBody => 'Toca para permitir notificaciones';

  @override
  String get permissionAlways => 'Siempre';

  @override
  String get permissionWhileInUse => 'Mientras se usa la app';

  @override
  String get permissionDenied => 'No permitido';

  @override
  String get permissionServiceOff =>
      'Los servicios de ubicación están desactivados';

  @override
  String get dataHeader => 'Tus datos';

  @override
  String get privacyBody =>
      'Tu ubicación solo se comparte con los grupos de los que formas parte y solo mientras lo tengas activado. El historial de ubicación se guarda por grupo. Al eliminar tu cuenta se borra tu perfil y sales de todos los grupos.';

  @override
  String versionLabel(String version) {
    return 'Versión $version';
  }

  @override
  String get mapDataSource => 'Datos del mapa';

  @override
  String get sessionExpiredTitle => 'Sesión cerrada';

  @override
  String notifArrived(String name, String place) {
    return '$name ha llegado a $place';
  }

  @override
  String notifLeft(String name, String place) {
    return '$name ha salido de $place';
  }

  @override
  String notifCheckIn(String name) {
    return '$name ha hecho check-in';
  }

  @override
  String get notifCheckInNoAddress => 'Abre Bruci para ver dónde';

  @override
  String notifLowBattery(String name) {
    return '$name tiene poca batería';
  }

  @override
  String notifLowBatteryBody(int level) {
    return 'Batería al $level %';
  }

  @override
  String notifJoined(String name, String circle) {
    return '$name se ha unido a $circle';
  }

  @override
  String notifCircleBody(String circle) {
    return '$circle';
  }

  @override
  String get channelPlaceAlerts => 'Avisos de lugar';

  @override
  String get channelBattery => 'Avisos de batería';

  @override
  String get channelCheckIns => 'Check-ins y novedades del grupo';

  @override
  String get backgroundNotificationTitle =>
      'Bruci está compartiendo tu ubicación';

  @override
  String get backgroundNotificationText => 'Tu grupo puede ver dónde estás.';

  @override
  String get errorNetwork =>
      'Sin conexión a internet. Inténtalo de nuevo cuando vuelvas a estar conectado.';

  @override
  String get errorPermissionDenied => 'No tienes permiso para hacer eso.';

  @override
  String get errorNotFound => 'No lo hemos encontrado.';

  @override
  String get errorAlreadyMember => 'Ya estás en este grupo.';

  @override
  String get errorAuthCancelled => 'Se ha cancelado el inicio de sesión.';

  @override
  String get errorAuthFailed =>
      'No hemos podido iniciar tu sesión. Inténtalo de nuevo.';

  @override
  String get errorAuthProviderUnsupported =>
      'Este método de inicio de sesión no está disponible en este dispositivo.';

  @override
  String get errorAccountDisabled => 'Esta cuenta se ha desactivado.';

  @override
  String get errorSessionExpired =>
      'Tu sesión ha caducado. Vuelve a iniciar sesión.';

  @override
  String get errorRequiresRecentLogin =>
      'Por seguridad, vuelve a iniciar sesión e inténtalo otra vez.';

  @override
  String get errorBackendUnavailable =>
      'El inicio de sesión no está disponible: el servicio en la nube de esta versión no está configurado.';

  @override
  String get errorLocationServicesDisabled =>
      'Los servicios de ubicación están desactivados en este dispositivo.';

  @override
  String get errorLocationPermissionDenied =>
      'Se necesita el permiso de ubicación para compartirla.';

  @override
  String get errorUnknown => 'Algo ha fallado. Inténtalo de nuevo.';

  @override
  String get searchTitle => 'Buscar';

  @override
  String get searchHint => 'Buscar personas o lugares';

  @override
  String get searchRecents => 'Recientes';

  @override
  String get searchEmptyTitle => 'Sin resultados';

  @override
  String get searchEmptyBody => 'Prueba con otro nombre o lugar.';

  @override
  String get rastroTitle => 'Rastro';

  @override
  String get rastroFeedHeaderTitle => 'Check-ins';

  @override
  String get rastroYourSlot => 'Tu rastro';

  @override
  String get rastroAddTooltip => 'Crear rastro';

  @override
  String get rastroViewOwnOption => 'Ver mi rastro';

  @override
  String get rastroRecordNewOption => 'Grabar nuevo rastro';

  @override
  String get rastroRecordTitle => 'Nuevo rastro';

  @override
  String get rastroRecordHint => 'Vídeo sin audio en bucle · 3 a 5 segundos';

  @override
  String get rastroDurationTooShort => 'Graba al menos 3 segundos.';

  @override
  String get rastroDurationTooLong =>
      'El vídeo debe durar como máximo 5 segundos.';

  @override
  String get rastroHoldToRecord => 'Mantén presionado para grabar (3 a 5 s)';

  @override
  String get rastroStopRecording => 'Detener grabación';

  @override
  String get rastroPublish => 'Publicar';

  @override
  String get rastroSelectGroupTitle => 'Elegir grupo';

  @override
  String get rastroRetake => 'Grabar de nuevo';

  @override
  String get rastroCompressing => 'Optimizando vídeo...';

  @override
  String get rastroCompressionFailed =>
      'No se pudo comprimir el vídeo. Inténtalo de nuevo.';

  @override
  String get rastroUploading => 'Subiendo rastro...';

  @override
  String get rastroPublished => 'Rastro publicado por 24h';

  @override
  String get rastroDeleted => 'Rastro eliminado';

  @override
  String get rastroDeleteConfirmTitle => '¿Eliminar rastro?';

  @override
  String get rastroDeleteConfirmBody =>
      'Se eliminará de inmediato para todo el grupo.';

  @override
  String get rastroExpiresBadge => '24h · Sin audio';

  @override
  String get rastroCameraUnavailable =>
      'Cámara no disponible en este dispositivo.';

  @override
  String get rastroSwipeHint => 'Desliza hacia arriba o abajo';

  @override
  String get rastroVideoUnavailable => 'Video no disponible por ahora.';

  @override
  String get rastroOptions => 'Opciones';

  @override
  String get groupsEmptyTitle => 'Aún no estás en ningún grupo';

  @override
  String get groupsEmptyBody =>
      'Crea un grupo. Después puedes añadir miembros entre tus conexiones.';

  @override
  String get groupDetailTitle => 'Grupo';

  @override
  String get groupEditTitle => 'Editar grupo';

  @override
  String get groupDescription => 'Descripción';

  @override
  String get groupDescriptionHint => '¿De qué trata este grupo? (opcional)';

  @override
  String get groupLocationHeader => 'Ubicación';

  @override
  String get groupShareLocation => 'Compartir mi ubicación';

  @override
  String get groupShareLocationBody =>
      'Solo para este grupo. Desactivado, el grupo ve que tu ubicación está en pausa.';

  @override
  String get groupAddPeople => 'Añadir miembros';

  @override
  String get groupAddConnectionsOnly =>
      'Solo tus conexiones se pueden añadir a un grupo. Para añadir a alguien nuevo, conéctate antes. Quien añades empieza con el uso compartido de ubicación desactivado.';

  @override
  String get groupAddNoConnectionsTitle => 'Aún no tienes conexiones';

  @override
  String get groupAddNoConnectionsBody =>
      'Solo tus conexiones se pueden añadir a un grupo. Conéctate primero con alguien y luego añádelo aquí.';

  @override
  String get groupAddAction => 'Añadir';

  @override
  String get groupAddAlreadyIn => 'Ya está en el grupo';

  @override
  String groupMemberAdded(String name) {
    return '$name se añadió al grupo';
  }

  @override
  String get errorNotConnected =>
      'Solo puedes añadir personas con las que estás conectado.';

  @override
  String get groupAddDescription => 'Añadir descripción';

  @override
  String get groupShareLocationShort => 'Compartir en este grupo';

  @override
  String get groupAddPeopleSub => 'miembros';

  @override
  String get groupYou => 'Tú';

  @override
  String get groupRemoveMember => 'Quitar miembro';

  @override
  String groupRemoveTitle(String name) {
    return '¿Quitar a $name del grupo?';
  }

  @override
  String get groupRemoveBody =>
      'El miembro sale del grupo al instante y deja de ver la ubicación de todos.';

  @override
  String get groupRemoveAction => 'Quitar';

  @override
  String groupMemberRemoved(String name) {
    return '$name fue quitado(a) del grupo';
  }

  @override
  String get groupRemoveHint =>
      'Cualquier miembro puede quitar a otro. El miembro sale del grupo al instante.';

  @override
  String get groupRemoveNoMembersTitle => 'Nadie más en el grupo';

  @override
  String get groupRemoveNoMembersBody =>
      'Eres el único miembro, así que no hay a quién quitar. Para cerrar el grupo, sal de él.';

  @override
  String get groupLeaveLastBody =>
      'Eres el último miembro: el grupo y todo lo que hay en él se eliminarán.';

  @override
  String errorGroupFull(int max) {
    return 'Este grupo está lleno: admite hasta $max miembros.';
  }

  @override
  String get groupCreateTitle => 'Nuevo grupo';

  @override
  String get groupCreateNoConnections =>
      'Puedes crear el grupo ahora y añadir miembros después, cuando tengas conexiones.';

  @override
  String groupCreateWithMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Crear con $count miembros',
      one: 'Crear con 1 miembro',
    );
    return '$_temp0';
  }

  @override
  String get groupCreateWithoutMembers => 'Crear sin miembros';

  @override
  String get connectionsTabFollowing => 'Siguiendo';

  @override
  String get connectionsTabFollowers => 'Seguidores';

  @override
  String get connectionsSearchHint => 'Buscar por nombre o código';

  @override
  String get connectionsScan => 'Escanear código QR';

  @override
  String get connectionsMyQr => 'Mi código QR';

  @override
  String get connectionsFollow => 'Seguir';

  @override
  String get connectionsFollowBack => 'Seguir también';

  @override
  String get connectionsRequested => 'Solicitado';

  @override
  String get connectionsCancelRequest => 'Cancelar';

  @override
  String get connectionsUnfollow => 'Dejar de seguir';

  @override
  String get connectionsRemove => 'Eliminar';

  @override
  String get connectionsRemoveFollower => 'Eliminar seguidor';

  @override
  String get connectionsAccept => 'Aceptar';

  @override
  String get connectionsReject => 'Rechazar';

  @override
  String get connectionsRejected => 'Solicitud rechazada.';

  @override
  String get connectionsMutual => 'Conexión mutua';

  @override
  String get connectionsFollowedBy => 'Te sigue';

  @override
  String get connectionsIncomingRequest => 'Solicitud recibida';

  @override
  String get connectionsPendingRequests => 'Solicitudes pendientes';

  @override
  String get connectionsFollowingEmptyTitle => 'Aún no sigues a nadie';

  @override
  String get connectionsFollowingEmptyBody =>
      'Encuentra personas por nombre, código o código QR.';

  @override
  String get connectionsFollowersEmptyTitle => 'Aún no tienes seguidores';

  @override
  String get connectionsFollowersEmptyBody =>
      'Comparte tu código QR para empezar a conectar.';

  @override
  String get connectionsNoResultsTitle => 'No se encontró a nadie';

  @override
  String get connectionsNoResultsBody =>
      'Prueba con otro nombre o código Bruci.';

  @override
  String get connectionsLoadErrorTitle =>
      'No se pudieron cargar las conexiones';

  @override
  String get connectionsLoadErrorBody =>
      'Revisa tu conexión e inténtalo de nuevo.';

  @override
  String get connectionsActionError =>
      'No se pudo actualizar esta conexión. Inténtalo de nuevo.';

  @override
  String get connectionsLoadMore => 'Cargar más';

  @override
  String get connectionsRetry => 'Intentar de nuevo';

  @override
  String get connectionsCameraErrorTitle => 'Cámara no disponible';

  @override
  String get connectionsCameraErrorBody =>
      'Permite el acceso a la cámara en ajustes para escanear códigos QR.';

  @override
  String get connectionsInvalidQr =>
      'Este no es un código Bruci válido. Escanea otro código QR.';

  @override
  String get connectionsScanBody => 'Apunta la cámara a un código QR de Bruci.';

  @override
  String get connectionsQrBody =>
      'Muestra este código QR para que encuentren tu perfil.';

  @override
  String get connectionsQrUnavailableTitle => 'Código no disponible';

  @override
  String get connectionsQrUnavailableBody =>
      'Conéctate a internet e inténtalo de nuevo.';

  @override
  String get connectionsCopyCode => 'Copiar código';

  @override
  String get connectionsCodeCopied => 'Código copiado.';

  @override
  String get connectionsShareCode => 'Compartir';

  @override
  String connectionsShareText(String code) {
    return 'Conéctate conmigo en Bruci usando el código $code';
  }

  @override
  String get connectionsUserFallbackName => 'Usuario';

  @override
  String get notificationsTitle => 'Notificaciones';

  @override
  String get notificationsEmptyTitle => 'Sin notificaciones';

  @override
  String get notificationsEmptyBody => 'Tus notificaciones aparecerán aquí.';

  @override
  String get welcomeTagline =>
      'Siempre está olfateando personas, mascotas, objetos y todo lo que te importa.';

  @override
  String get authOrDivider => 'o';

  @override
  String get emailHint => 'Correo electrónico';

  @override
  String get passwordHint => 'Contraseña';

  @override
  String get continueWithEmail => 'Continuar con correo';

  @override
  String get validationInvalidEmail => 'Introduce un correo electrónico válido';

  @override
  String get validationPasswordTooShort =>
      'La contraseña debe tener al menos 6 caracteres';

  @override
  String get welcomeTermsPrefix => 'Al continuar, aceptas nuestras ';

  @override
  String get welcomeTermsAnd => ' y ';

  @override
  String get termsOfUse => 'Condiciones de uso';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get errorInvalidEmail =>
      'La dirección de correo electrónico no es válida.';

  @override
  String get errorInvalidCredentials =>
      'Correo electrónico o contraseña incorrectos.';

  @override
  String get errorEmailAlreadyInUse =>
      'Este correo ya está registrado. Intenta iniciar sesión.';

  @override
  String get errorWeakPassword =>
      'Elige una contraseña más segura de al menos 8 caracteres.';

  @override
  String get errorTooManyRequests =>
      'Demasiados intentos. Espera un momento e inténtalo de nuevo.';

  @override
  String get orTryWithEmail => 'O intenta con tu correo';

  @override
  String get orTryWithEmailPrefix => 'O intenta con tu ';

  @override
  String get orTryWithEmailHighlight => 'correo';

  @override
  String get emailAuthTitle => 'Correo electrónico';

  @override
  String get emailAuthSignInTab => 'Iniciar sesión';

  @override
  String get emailAuthSignUpTab => 'Crear cuenta';

  @override
  String get emailPlaceholder => 'nombre@ejemplo.com';

  @override
  String get confirmPasswordHint => 'Confirmar contraseña';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get passwordResetSent =>
      'Enviamos un enlace para restablecer tu contraseña a tu correo.';

  @override
  String get passwordRuleMinLength => 'Al menos 8 caracteres';

  @override
  String get passwordRuleUppercase => 'Al menos una letra mayúscula';

  @override
  String get passwordRuleLowercase => 'Al menos una letra minúscula';

  @override
  String get passwordRuleNumber => 'Al menos un número';

  @override
  String get validationPasswordRequirements =>
      'La contraseña debe cumplir todos los requisitos anteriores';

  @override
  String get validationPasswordMismatch => 'Las contraseñas no coinciden';

  @override
  String get validationAcceptTerms =>
      'Acepta las Condiciones de uso y la Política de privacidad para continuar';

  @override
  String get emailAuthSignInAction => 'Iniciar sesión';

  @override
  String get emailAuthCreateAccount => 'Crear cuenta';

  @override
  String get verifyEmailTitle => 'Verifica tu correo';

  @override
  String verifyEmailBody(String email) {
    return 'Enviamos un enlace de verificación a $email. Abre el enlace en tu bandeja de entrada y toca abajo para continuar.';
  }

  @override
  String get verifyEmailCheckAction => 'Ya verifiqué mi correo';

  @override
  String get verifyEmailResend => 'Reenviar correo de verificación';

  @override
  String verifyEmailResendCooldown(int seconds) {
    return 'Reenviar en ${seconds}s';
  }

  @override
  String get verifyEmailResent =>
      'Correo de verificación reenviado. Revisa tu bandeja de entrada y spam.';

  @override
  String get verifyEmailNotYet =>
      'Tu correo aún no está verificado. Abre el enlace que enviamos e inténtalo de nuevo.';

  @override
  String get verifyEmailUseAnother => 'Usar otra cuenta';

  @override
  String get checkInSheetTitle => 'Hacer check-in';

  @override
  String get checkInSearchHint => 'Buscar lugares o direcciones';

  @override
  String get checkInNearbyPlaces => 'Lugares cercanos';

  @override
  String get checkInCurrentLocation => 'Ubicación actual';

  @override
  String get checkInCustomPlaceAction => 'Usar nombre personalizado';

  @override
  String get checkInCustomPlaceHint =>
      'Nombre del lugar (ej. Café de la esquina)';

  @override
  String get checkInLocationError => 'No se pudo obtener tu ubicación actual.';

  @override
  String get checkInNoPlacesFound =>
      'No se encontraron lugares. Puedes usar un nombre personalizado.';

  @override
  String get checkInCommentHint => 'Agrega un comentario (opcional)';

  @override
  String get checkInAddPhoto => 'Foto';

  @override
  String get checkInAddRastro => 'Rastro';

  @override
  String get checkInRastroAttached => 'Rastro adjuntado';

  @override
  String get checkInShareWith => 'Compartir con';

  @override
  String get checkInPublish => 'Publicar check-in';

  @override
  String get checkInPublishing => 'Publicando...';

  @override
  String get checkInViewOnMap => 'Ver en el mapa';

  @override
  String get placeCategory => 'Categoría';

  @override
  String get placeCategoryHome => 'Casa';

  @override
  String get placeCategorySchool => 'Escuela';

  @override
  String get placeCategoryWork => 'Trabajo';

  @override
  String get placeCategoryGym => 'Gimnasio';

  @override
  String get placeCategoryCollege => 'Universidad';

  @override
  String get placeCategoryOther => 'Otro';

  @override
  String get placeScheduleHeader => 'Días y horarios (opcional)';

  @override
  String get placeScheduleToggle => 'Limitar días y horarios';

  @override
  String get placeScheduleStart => 'Inicio';

  @override
  String get placeScheduleEnd => 'Fin';

  @override
  String get placeScheduleAlways => 'Todos los días, todo el día';

  @override
  String get placeMemberNotSharing => 'Ubicación en pausa';

  @override
  String get rastroCommentHint => 'Agrega un comentario';

  @override
  String get notifPublishingCheckInTitle => 'Publicando check-in';

  @override
  String get notifPublishingRastroTitle => 'Publicando rastro';

  @override
  String get notifPublishingBody => 'Tu publicación se está generando...';

  @override
  String get notifCheckInPublishedTitle => 'Check-in publicado';

  @override
  String get notifCheckInPublishedBody => 'Tu check-in ya está en el feed.';

  @override
  String get notifRastroPublishedTitle => 'Rastro publicado';

  @override
  String get notifRastroPublishedBody => 'Tu rastro ya está en el feed.';

  @override
  String get notifPublishFailedTitle => 'Error al publicar';
}
