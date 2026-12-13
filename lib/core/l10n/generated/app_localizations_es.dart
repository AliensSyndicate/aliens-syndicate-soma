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
      'Ve a tu círculo en un mapa privado y en tiempo real.';

  @override
  String get welcomeSlide2Title => 'Entérate de cuándo llegan';

  @override
  String get welcomeSlide2Body =>
      'Recibe un aviso cuando alguien llega a un lugar guardado o sale de él.';

  @override
  String get welcomeSlide3Title => 'Ayuda cuando cuenta';

  @override
  String get welcomeSlide3Body =>
      'Envía un SOS a tu círculo y a tus contactos de emergencia en segundos.';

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
  String get onboardingNameSubtitle =>
      'Tu círculo verá este nombre en el mapa.';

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
      'Con una foto, tu círculo te encuentra fácilmente en el mapa.';

  @override
  String get addPhoto => 'Añadir foto';

  @override
  String get changePhoto => 'Cambiar foto';

  @override
  String get takePhoto => 'Hacer foto';

  @override
  String get chooseFromLibrary => 'Elegir de la galería';

  @override
  String get joinCircleTitle => 'Introduce tu código de invitación';

  @override
  String get joinCircleSubtitle =>
      'Pide el código de seis caracteres a quien te invitó.';

  @override
  String get inviteCodeHint => 'ABC-DEF';

  @override
  String get inviteCodeHelp => 'Los códigos tienen seis letras o números.';

  @override
  String get createCircleInstead => 'No tengo código: crear un círculo nuevo';

  @override
  String get createCircleTitle => 'Ponle nombre a tu círculo';

  @override
  String get createCircleSubtitle =>
      'Por ejemplo: Familia, Amigos o Compañeros de piso.';

  @override
  String get circleNameHint => 'Nombre del círculo';

  @override
  String get validationCircleNameRequired =>
      'Introduce un nombre para el círculo';

  @override
  String get roleTitle => '¿Cuál es tu papel en este círculo?';

  @override
  String get roleMom => 'Madre';

  @override
  String get roleDad => 'Padre';

  @override
  String get roleSon => 'Hijo';

  @override
  String get roleDaughter => 'Hija';

  @override
  String get roleGrandparent => 'Abuelo/a';

  @override
  String get rolePartner => 'Pareja';

  @override
  String get roleFriend => 'Amigo/a';

  @override
  String get roleOther => 'Otro';

  @override
  String inviteTitle(String circle) {
    return 'Invita a personas a $circle';
  }

  @override
  String get inviteSubtitle =>
      'Comparte este código con quienes quieras añadir.';

  @override
  String inviteValidUntil(String date) {
    return 'Código activo hasta el $date';
  }

  @override
  String get inviteExpired => 'Este código ha caducado. Crea uno nuevo.';

  @override
  String inviteShareMessage(String circle, String code) {
    return 'Únete a mi círculo \"$circle\" en Bruci con el código $code';
  }

  @override
  String get shareCode => 'Enviar código';

  @override
  String get copyCode => 'Copiar';

  @override
  String get codeCopied => 'Código copiado';

  @override
  String get newCode => 'Nuevo código';

  @override
  String get permissionLocationTitle => 'Comparte tu ubicación';

  @override
  String get permissionLocationBody =>
      'Bruci necesita tu ubicación \"Siempre\" para que tu círculo vea dónde estás y reciba avisos de llegada, incluso con la app cerrada.';

  @override
  String get allowLocation => 'Permitir ubicación';

  @override
  String get permissionLocationDenied =>
      'El acceso a la ubicación está desactivado. Actívalo en Ajustes para que tu círculo te vea.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get permissionNotificationsTitle => 'Activa las notificaciones';

  @override
  String get permissionNotificationsBody =>
      'Entérate cuando alguien llega o se va, hace check-in, envía un SOS o se queda sin batería.';

  @override
  String get allowNotifications => 'Permitir notificaciones';

  @override
  String get tabLocation => 'Ubicación';

  @override
  String get tabDriving => 'Conducción';

  @override
  String get tabSafety => 'Seguridad';

  @override
  String get tabMembership => 'Suscripción';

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
  String get checkInSent => 'Check-in enviado a tu círculo';

  @override
  String get checkInFailed => 'Tu ubicación aún no está disponible';

  @override
  String get sos => 'SOS';

  @override
  String get locationOffBanner =>
      'Tu ubicación está desactivada. Tu círculo no puede verte.';

  @override
  String get turnOn => 'Activar';

  @override
  String get sheetPeople => 'Personas';

  @override
  String get sheetItems => 'Objetos';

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
  String get itemsEmptyTitle => 'Aún no hay objetos';

  @override
  String get itemsEmptyBody =>
      'Los localizadores Bluetooth de objetos no son compatibles en esta versión.';

  @override
  String get circlesTitle => 'Tus círculos';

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
  String get createCircle => 'Crear un círculo';

  @override
  String get joinCircle => 'Unirse a un círculo';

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
  String drivingAt(String speed) {
    return 'Conduciendo · $speed';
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
  String get placeAlertsLimitBanner =>
      'Tu plan incluye avisos para 2 lugares. Mejora tu plan para tener avisos ilimitados.';

  @override
  String get placeAlertsNoMembers =>
      'Invita a personas a tu círculo para recibir avisos sobre ellas.';

  @override
  String get alertArrives => 'Llega';

  @override
  String get alertLeaves => 'Sale';

  @override
  String get deletePlaceTitle => '¿Eliminar lugar?';

  @override
  String deletePlaceBody(String place) {
    return '$place y sus avisos se eliminarán para todo el círculo.';
  }

  @override
  String historyTitle(String name) {
    return 'Historial de $name';
  }

  @override
  String historyLimitNote(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Tu plan muestra $days días de historial.',
      one: 'Tu plan muestra 1 día de historial.',
    );
    return '$_temp0';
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
  String get drivingTitle => 'Conducción';

  @override
  String get drivingThisWeek => 'Últimos 7 días';

  @override
  String get drivesLabel => 'Trayectos';

  @override
  String get distanceLabel => 'Distancia';

  @override
  String get topSpeedLabel => 'Vel. máxima';

  @override
  String get recentDrives => 'Trayectos recientes';

  @override
  String get drivesEmptyTitle => 'Aún no hay trayectos';

  @override
  String get drivesEmptyBody =>
      'Los trayectos se detectan automáticamente cuando la detección de conducción está activada.';

  @override
  String driveTitle(String distance, String duration) {
    return '$distance · $duration';
  }

  @override
  String get driveDetectionOffBanner =>
      'La detección de conducción está desactivada en este móvil.';

  @override
  String get driverReportsTitle => 'Informes de conducción';

  @override
  String get driverReportsBody =>
      'Frenazos, aceleraciones bruscas y uso del móvil al volante.';

  @override
  String get driverReportsLimited =>
      'Los eventos detallados de conducción necesitan sensores de movimiento que esta versión aún no lee.';

  @override
  String get safetyTitle => 'Seguridad';

  @override
  String get sosCardTitle => 'Aviso de ayuda SOS';

  @override
  String get sosCardBody =>
      'Avisa a tu círculo y a tus contactos de emergencia con tu ubicación.';

  @override
  String get safetyFeatures => 'Funciones de seguridad';

  @override
  String get emergencyContacts => 'Contactos de emergencia';

  @override
  String emergencyContactsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contactos',
      one: '1 contacto',
      zero: 'Ninguno añadido',
    );
    return '$_temp0';
  }

  @override
  String get crashDetection => 'Detección de accidentes';

  @override
  String get crashDetectionBody =>
      'Recibe ayuda automáticamente tras un accidente de coche.';

  @override
  String get crashDetectionUnavailable =>
      'Necesita sensores de movimiento que esta versión aún no lee.';

  @override
  String get driveDetection => 'Detección de conducción';

  @override
  String get driveDetectionBody =>
      'Detecta trayectos en este móvil para crear los resúmenes de conducción.';

  @override
  String get sosHoldTitle => 'Mantén pulsado para enviar SOS';

  @override
  String get sosHoldBody =>
      'Tu círculo y tus contactos de emergencia recibirán tu ubicación.';

  @override
  String get sosCountdownTitle => 'Enviando SOS';

  @override
  String get sosCountdownBody => 'Cancela ahora si ha sido un error.';

  @override
  String get sosSentTitle => 'SOS enviado';

  @override
  String get sosSentBody => 'Se ha avisado a tu círculo con tu ubicación.';

  @override
  String get sosSendNow => 'Enviar ahora';

  @override
  String get sosImSafe => 'Estoy bien';

  @override
  String sosContactsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contactos de emergencia recibirán un SMS.',
      one: '1 contacto de emergencia recibirá un SMS.',
      zero:
          'Añade contactos de emergencia en Seguridad para avisarles por SMS.',
    );
    return '$_temp0';
  }

  @override
  String sosSms(String name, String link) {
    return '$name ha enviado un SOS desde Bruci. Ubicación: $link';
  }

  @override
  String sosSmsNoLocation(String name) {
    return '$name ha enviado un SOS desde Bruci. Su ubicación no está disponible.';
  }

  @override
  String get emergencyContactsBody =>
      'Estas personas reciben un SMS con tu ubicación cuando envías un SOS.';

  @override
  String get contactsEmptyTitle => 'No hay contactos de emergencia';

  @override
  String get contactsEmptyBody =>
      'Añade a alguien de fuera de tu círculo que deba saber de ti en una emergencia.';

  @override
  String get addContact => 'Añadir contacto';

  @override
  String get editContact => 'Editar contacto';

  @override
  String get contactName => 'Nombre';

  @override
  String get contactPhone => 'Número de teléfono';

  @override
  String get validationNameRequired => 'Introduce un nombre';

  @override
  String get validationPhoneInvalid => 'Introduce un número de teléfono válido';

  @override
  String get deleteContactTitle => '¿Quitar este contacto?';

  @override
  String get membershipTitle => 'Suscripción';

  @override
  String get currentPlan => 'Plan actual:';

  @override
  String get tierFree => 'Gratis';

  @override
  String get tierSilver => 'Silver';

  @override
  String get tierGold => 'Gold';

  @override
  String get tierPlatinum => 'Platinum';

  @override
  String get featureUnlimitedPlaceAlerts => 'Avisos de lugar ilimitados';

  @override
  String featurePlaceAlertsLimited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avisos para $count lugares',
      one: 'Avisos para 1 lugar',
    );
    return '$_temp0';
  }

  @override
  String featureHistoryDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días de historial de ubicación',
      one: '1 día de historial de ubicación',
    );
    return '$_temp0';
  }

  @override
  String get featureCrashDetection => 'Detección de accidentes';

  @override
  String get featureDriverReports => 'Informes de conducción';

  @override
  String get featureSos => 'Aviso de ayuda SOS';

  @override
  String get planIncluded => 'Incluido en tu plan';

  @override
  String upgradeTo(String plan) {
    return 'Mejorar a $plan';
  }

  @override
  String get purchaseTitle => 'Suscripciones';

  @override
  String get membershipNote =>
      'Las funciones de los planes se muestran para compararlas. La tienda indica los precios al comprar.';

  @override
  String circleSettingsHeader(String circle) {
    return 'Ajustes del círculo · $circle';
  }

  @override
  String get universalSettingsHeader => 'Ajustes generales';

  @override
  String get circleManagement => 'Gestionar círculo';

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
      'Tu círculo seguirá viendo tu última ubicación hasta que vuelvas a iniciar sesión.';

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
      'Saldrás de todos tus círculos y se borrarán tus datos. No se puede deshacer.';

  @override
  String get circleName => 'Nombre del círculo';

  @override
  String get renameCircle => 'Cambiar nombre del círculo';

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
  String get adminLabel => 'Administrador';

  @override
  String get makeAdmin => 'Hacer administrador';

  @override
  String get removeAdmin => 'Quitar permisos de administrador';

  @override
  String get removeFromCircle => 'Quitar del círculo';

  @override
  String removeMemberTitle(String name) {
    return '¿Quitar a $name?';
  }

  @override
  String get removeMemberBody =>
      'Dejará de ver este círculo y tú dejarás de ver su ubicación.';

  @override
  String get leaveCircle => 'Salir del círculo';

  @override
  String leaveCircleTitle(String circle) {
    return '¿Salir de $circle?';
  }

  @override
  String get leaveCircleBody =>
      'Dejarás de compartir tu ubicación con este círculo.';

  @override
  String get locationSharingBody =>
      'Elige qué círculos pueden ver tu ubicación. Si lo desactivas, el círculo verá que tu ubicación está en pausa.';

  @override
  String get sharingOn => 'Compartiendo tu ubicación';

  @override
  String get sharingOff => 'Ubicación en pausa';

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
  String get sosAlerts => 'Avisos de SOS';

  @override
  String get sosAlertsBody => 'Cuando alguien envíe o cancele un SOS';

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
      'Tu ubicación solo se comparte con los círculos de los que formas parte y solo mientras lo tengas activado. El historial de ubicación se guarda por círculo. Al eliminar tu cuenta se borra tu perfil y sales de todos los círculos.';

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
  String notifSos(String name) {
    return '$name ha enviado un SOS';
  }

  @override
  String get notifSosBody => 'Abre Bruci para ver su ubicación';

  @override
  String notifSosCancelled(String name) {
    return '$name está bien y ha cancelado el SOS';
  }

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
  String get channelSafety => 'Avisos de seguridad';

  @override
  String get channelBattery => 'Avisos de batería';

  @override
  String get channelCheckIns => 'Check-ins y novedades del círculo';

  @override
  String get backgroundNotificationTitle =>
      'Bruci está compartiendo tu ubicación';

  @override
  String get backgroundNotificationText => 'Tu círculo puede ver dónde estás.';

  @override
  String get errorNetwork =>
      'Sin conexión a internet. Inténtalo de nuevo cuando vuelvas a estar conectado.';

  @override
  String get errorPermissionDenied => 'No tienes permiso para hacer eso.';

  @override
  String get errorNotFound => 'No lo hemos encontrado.';

  @override
  String get errorInvalidInviteCode =>
      'Ese código no es válido. Revísalo e inténtalo de nuevo.';

  @override
  String get errorExpiredInviteCode =>
      'Ese código ha caducado. Pide uno nuevo.';

  @override
  String get errorAlreadyMember => 'Ya estás en este círculo.';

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
  String get errorPurchaseUnavailable =>
      'Las suscripciones aún no están disponibles en esta versión.';

  @override
  String get errorPlaceAlertLimit =>
      'Tu plan incluye avisos para 2 lugares. Desactiva los avisos de otro lugar o mejora tu plan.';

  @override
  String get errorNotAdmin =>
      'Solo los administradores del círculo pueden hacer eso.';

  @override
  String get errorLastAdmin =>
      'Haz administrador a otra persona antes de salir.';

  @override
  String get errorLocationServicesDisabled =>
      'Los servicios de ubicación están desactivados en este dispositivo.';

  @override
  String get errorLocationPermissionDenied =>
      'Se necesita el permiso de ubicación para compartirla.';

  @override
  String get errorUnknown => 'Algo ha fallado. Inténtalo de nuevo.';
}
