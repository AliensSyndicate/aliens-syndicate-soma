import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/geo.dart';
import '../../../services/geocoding/geocoding_service.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_icon.dart';

/// Pin provisório (pressão longa ou resultado de busca de endereço). Nunca é
/// persistido: some quando o sheet fecha.
class TemporaryPinMarker extends StatelessWidget {
  const TemporaryPinMarker({super.key});

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey<String>('temporary-pin'),
    width: Sizes.placeMarker,
    height: Sizes.placeMarker,
    decoration: BoxDecoration(
      color: AppColors.danger,
      shape: BoxShape.circle,
      border: Border.all(
        color: BorderColors.markerOutline,
        width: BorderWidths.thick,
      ),
      boxShadow: Shadows.marker,
    ),
    child: const Center(
      child: AppIcon(
        AppIcons.place,
        size: IconSizes.sm,
        color: TextColors.inverse,
      ),
    ),
  );
}

/// Conteúdo do bottom sheet do pin temporário: nome, endereço aproximado e
/// coordenadas, com as ações Salvar local e Rota.
class TemporaryPinSheet extends StatefulWidget {
  const TemporaryPinSheet({
    super.key,
    required this.coordinate,
    required this.geocoding,
    this.knownAddress,
    this.knownName,
    required this.onSave,
    required this.onRoute,
  });

  final GeoCoordinate coordinate;
  final GeocodingService geocoding;

  /// Endereço já conhecido (resultado de busca); evita nova consulta.
  final String? knownAddress;
  final String? knownName;
  final void Function(String? address) onSave;
  final VoidCallback onRoute;

  @override
  State<TemporaryPinSheet> createState() => _TemporaryPinSheetState();
}

class _TemporaryPinSheetState extends State<TemporaryPinSheet> {
  String? _address;

  @override
  void initState() {
    super.initState();
    _address = widget.knownAddress;
    if (_address == null) _resolve();
  }

  Future<void> _resolve() async {
    // Serviço externo: sem resposta (ou sem rede) mantemos só as coordenadas.
    final String? a = await widget.geocoding.addressFor(widget.coordinate);
    if (mounted && a != null) setState(() => _address = a);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Padding(
      key: const ValueKey<String>('temporary-pin-sheet'),
      padding: const EdgeInsets.fromLTRB(
        Spacings.lg,
        Spacings.xs,
        Spacings.lg,
        Spacings.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(widget.knownName ?? l10n.tempPinTitle, style: TextStyles.title),
          const SizedBox(height: Spacings.xs),
          if (_address != null)
            Text(
              _address!,
              key: const ValueKey<String>('temporary-pin-address'),
              style: TextStyles.body,
            ),
          Text(
            widget.coordinate.toString(),
            key: const ValueKey<String>('temporary-pin-coordinates'),
            style: TextStyles.caption,
          ),
          const SizedBox(height: Spacings.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: AppButton(
                  key: const ValueKey<String>('temporary-pin-save'),
                  label: l10n.tempPinSavePlace,
                  icon: AppIcons.place,
                  onPressed: () => widget.onSave(_address),
                ),
              ),
              const SizedBox(width: Spacings.sm),
              Expanded(
                child: AppButton(
                  key: const ValueKey<String>('temporary-pin-route'),
                  label: l10n.tempPinRoute,
                  icon: AppIcons.directions,
                  variant: AppButtonVariant.secondary,
                  onPressed: widget.onRoute,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
