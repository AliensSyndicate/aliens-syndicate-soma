import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design/tokens.dart';
import '../../core/l10n/error_messages.dart';
import '../../core/l10n/formatters.dart';
import '../../core/l10n/l10n.dart';
import '../../core/utils/geo.dart';
import '../../data/models/group.dart';
import '../../data/models/place.dart';
import '../../domain/trips/destination_trip.dart';
import '../../services/geocoding/geocoding_service.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_checkbox.dart';
import '../../shared/widgets/app_icon.dart';
import '../../shared/widgets/feedback_views.dart';
import '../../shared/widgets/app_list_tile.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/section_header.dart';
import '../../domain/follow/trip_follow.dart';
import '../follow/follow_controller.dart';
import '../groups/group_controller.dart';
import '../trips/trip_controller.dart';

/// Modo Destino (Plus): escolher o destino e quem é avisado, ou acompanhar e
/// encerrar a viagem em andamento.
class TripScreen extends StatefulWidget {
  const TripScreen({super.key});

  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _Destination {
  const _Destination(this.name, this.coordinate, {this.placeId});

  final String name;
  final GeoCoordinate coordinate;
  final String? placeId;
}

class _TripScreenState extends State<TripScreen> {
  final TextEditingController _query = TextEditingController();
  _Destination? _picked;
  List<AddressMatch> _matches = const <AddressMatch>[];
  bool _searched = false;
  bool _busy = false;
  Set<String>? _groups;
  Duration? _expectedIn;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final String q = _query.text.trim();
    if (q.isEmpty) return;
    final List<AddressMatch> found = await context.services.backends.geocoding.search(q);
    if (!mounted) return;
    setState(() {
      _matches = found;
      _searched = true;
    });
  }

  Future<void> _start(Set<String> groups) async {
    final _Destination? d = _picked;
    if (d == null || groups.isEmpty) return;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await context.services.trips.start(
        name: d.name,
        destination: d.coordinate,
        groupIds: groups,
        placeId: d.placeId,
        expectedIn: _expectedIn,
      );
      if (mounted) showAppSnack(context, l10n.tripStarted);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _end() async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await context.services.trips.end();
      if (mounted) showAppSnack(context, l10n.tripEnded);
    } on Object catch (e) {
      if (mounted) showAppSnack(context, l10n.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final TripController trips = context.services.trips;
    return Scaffold(
      backgroundColor: BackgroundColors.grouped,
      appBar: AppTopBar(title: l10n.tripTitle),
      body: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[trips, context.services.groups, context.services.follow]),
        builder: (BuildContext context, _) {
          final DestinationTrip? active = trips.active;
          return ListView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + Spacings.xl,
            ),
            children: <Widget>[
              Padding(
                padding: Paddings.screenAll,
                child: Text(l10n.tripNote, style: TextStyles.footnote),
              ),
              ..._followSection(l10n),
              if (active != null) ..._activeTrip(l10n, active) else ..._newTrip(l10n, trips),
            ],
          );
        },
      ),
    );
  }

  /// Pedidos para me acompanhar (aceitar/recusar) e quem já está autorizado
  /// (encerrar). Só quem tem Plus no grupo ativo vê isso.
  List<Widget> _followSection(AppLocalizations l10n) {
    final FollowController follow = context.services.follow;
    final GroupController groups = context.services.groups;
    final List<TripFollow> incoming = follow.incoming;
    final List<TripFollow> granted = follow.granted;
    if (incoming.isEmpty && granted.isEmpty) return const <Widget>[];
    String nameOf(String uid) => groups.memberById(uid)?.firstName ?? '?';
    final MaterialLocalizations dates = MaterialLocalizations.of(context);
    Future<void> run(Future<void> Function() action, String done) async {
      try {
        await action();
        if (mounted) showAppSnack(context, done);
      } on Object catch (e) {
        if (mounted) showAppSnack(context, l10n.errorMessage(e));
      }
    }

    return <Widget>[
      Padding(
        padding: const EdgeInsets.only(left: Spacings.lg),
        child: SectionHeader(l10n.followSectionTitle),
      ),
      for (final TripFollow f in incoming)
        Padding(
          key: ValueKey<String>('follow-incoming-${f.followerUid}'),
          padding: Paddings.screenAll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.followIncoming(nameOf(f.followerUid)), style: TextStyles.body),
              const SizedBox(height: Spacings.xxs),
              Text(l10n.followIncomingBody, style: TextStyles.footnote),
              const SizedBox(height: Spacings.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: AppButton(
                      key: ValueKey<String>('follow-accept-${f.followerUid}'),
                      label: l10n.followAccept,
                      small: true,
                      onPressed: () => run(() => follow.accept(f), l10n.followAccepted),
                    ),
                  ),
                  const SizedBox(width: Spacings.sm),
                  Expanded(
                    child: AppButton(
                      key: ValueKey<String>('follow-decline-${f.followerUid}'),
                      label: l10n.followDecline,
                      variant: AppButtonVariant.secondary,
                      small: true,
                      onPressed: () => run(() => follow.end(f), l10n.followEnded),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      for (final TripFollow f in granted)
        AppListTile(
          key: ValueKey<String>('follow-granted-${f.followerUid}'),
          leadingIcon: AppIcons.route,
          title: l10n.followGranted(
            nameOf(f.followerUid),
            dates.formatTimeOfDay(TimeOfDay.fromDateTime(f.expiresAt!)),
          ),
          trailing: TextButton(
            key: ValueKey<String>('follow-stop-${f.followerUid}'),
            onPressed: () => run(() => follow.end(f), l10n.followEnded),
            child: Text(l10n.followStop),
          ),
        ),
    ];
  }

  List<Widget> _activeTrip(AppLocalizations l10n, DestinationTrip trip) => <Widget>[
    AppListTile(
      key: const ValueKey<String>('trip-active'),
      leadingIcon: AppIcons.route,
      title: l10n.tripActiveTitle(trip.name),
      subtitle: trip.hasDeparted ? l10n.tripActiveMoving : l10n.tripActiveWaiting,
      showDivider: false,
    ),
    if (trip.expectedArrival != null)
      Padding(
        key: const ValueKey<String>('trip-expected-at'),
        padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
        child: Text(
          l10n.tripExpectedAt(Formatters(Localizations.localeOf(context), l10n, context.services.settings.value.distanceUnit).time(trip.expectedArrival!)),
          style: TextStyles.footnote,
        ),
      ),
    Padding(
      padding: Paddings.screenAll,
      child: AppButton(
        key: const ValueKey<String>('trip-end'),
        label: l10n.tripEnd,
        variant: AppButtonVariant.danger,
        loading: _busy,
        onPressed: _busy ? null : _end,
      ),
    ),
  ];

  List<Widget> _newTrip(AppLocalizations l10n, TripController trips) {
    final List<Group> eligible = trips.eligibleGroups;
    if (eligible.isEmpty) {
      return <Widget>[
        Padding(
          padding: Paddings.screenAll,
          child: Text(
            l10n.tripNoEligible,
            key: const ValueKey<String>('trip-no-eligible'),
            style: TextStyles.body,
          ),
        ),
      ];
    }
    final Set<String> groups = (_groups ?? eligible.map((Group g) => g.id).toSet())
      ..removeWhere((String id) => !eligible.any((Group g) => g.id == id));
    final List<Place> mine = context.services.groups.myPlaces;
    return <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(Spacings.lg, 0, Spacings.lg, Spacings.sm),
        child: Text(l10n.tripIntro, style: TextStyles.bodySecondary),
      ),
      Padding(
        padding: const EdgeInsets.only(left: Spacings.lg),
        child: SectionHeader(l10n.tripPickPlace),
      ),
      for (final Place p in mine)
        AppListTile(
          key: ValueKey<String>('trip-place-${p.id}'),
          leadingIcon: AppIcons.place,
          title: p.name,
          subtitle: p.address,
          trailing: _picked?.placeId == p.id
              ? const AppIcon(AppIcons.check, color: AppColors.primary)
              : null,
          onTap: () => setState(
            () => _picked = _Destination(p.name, p.center, placeId: p.id),
          ),
        ),
      Padding(
        padding: Paddings.screenAll,
        child: Row(
          children: <Widget>[
            Expanded(
              child: AppTextField(
                key: const ValueKey<String>('trip-search'),
                controller: _query,
                hint: l10n.tripSearchHint,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
              ),
            ),
            IconButton(
              key: const ValueKey<String>('trip-search-go'),
              icon: const AppIcon(AppIcons.search),
              onPressed: _search,
            ),
          ],
        ),
      ),
      if (_searched && _matches.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
          child: Text(l10n.tripNoResults, style: TextStyles.footnote),
        ),
      for (int i = 0; i < _matches.length; i++)
        AppListTile(
          key: ValueKey<String>('trip-match-$i'),
          leadingIcon: AppIcons.directions,
          title: _matches[i].label,
          trailing: _picked?.placeId == null && _picked?.coordinate == _matches[i].coordinate
              ? const AppIcon(AppIcons.check, color: AppColors.primary)
              : null,
          onTap: () => setState(
            () => _picked = _Destination(_matches[i].label, _matches[i].coordinate),
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(left: Spacings.lg),
        child: SectionHeader(l10n.tripNotify),
      ),
      for (final Group g in eligible)
        AppListTile(
          key: ValueKey<String>('trip-group-${g.id}'),
          leadingIcon: AppIcons.group,
          title: g.name,
          trailing: AppCheckbox(
            value: groups.contains(g.id),
            onChanged: (bool v) => setState(() {
              final Set<String> next = Set<String>.of(groups);
              v ? next.add(g.id) : next.remove(g.id);
              _groups = next;
            }),
          ),
          onTap: () => setState(() {
            final Set<String> next = Set<String>.of(groups);
            next.contains(g.id) ? next.remove(g.id) : next.add(g.id);
            _groups = next;
          }),
        ),
      Padding(
        padding: const EdgeInsets.only(left: Spacings.lg),
        child: SectionHeader(l10n.tripExpectedLabel),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacings.lg),
        child: Wrap(
          spacing: Spacings.xs,
          children: <Widget>[
            for (final Duration? d in <Duration?>[null, const Duration(minutes: 15), const Duration(minutes: 30), const Duration(hours: 1), const Duration(hours: 2)])
              ChoiceChip(
                key: ValueKey<String>('trip-expected-${d?.inMinutes ?? 'none'}'),
                label: Text(d == null ? l10n.tripExpectedNone : d.inHours >= 1 ? l10n.tripExpectedHours(d.inHours) : l10n.tripExpectedMinutes(d.inMinutes)),
                selected: _expectedIn == d,
                onSelected: (_) => setState(() => _expectedIn = d),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(Spacings.lg, Spacings.xs, Spacings.lg, 0),
        child: Text(l10n.tripExpectedNote, style: TextStyles.footnote),
      ),
      Padding(
        padding: Paddings.screenAll,
        child: AppButton(
          key: const ValueKey<String>('trip-start'),
          label: l10n.tripStart,
          loading: _busy,
          onPressed: _busy || _picked == null || groups.isEmpty
              ? null
              : () => _start(groups),
        ),
      ),
    ];
  }
}
