import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../design/ui.dart';

class LegalDocumentSection extends StatelessWidget {
  final String title, body;
  const LegalDocumentSection({
    super.key,
    required this.title,
    required this.body,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: Pad.listItem,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(title, style: Type.lead),
        const SizedBox(height: Gap.xs),
        label(context, body),
      ],
    ),
  );
}

class InfoDocument extends StatefulWidget {
  const InfoDocument({super.key});

  @override
  State<InfoDocument> createState() => InfoDocumentState();
}

class InfoDocumentState extends State<InfoDocument> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppText('Soma', style: Type.heading),
      const SizedBox(height: Gap.s),
      const AppText('Calendário de contas', style: Type.body),
      const SizedBox(height: Gap.wide),
      const LegalDocumentSection(
        title: 'Sobre o app',
        body: 'Organize receitas e despesas, acompanhe vencimentos e planeje suas compras.',
      ),
      const LegalDocumentSection(
        title: 'Desenvolvido por',
        body: 'Aliens Syndicate Inc.',
      ),
      FutureBuilder<PackageInfo>(
        future: _packageInfo,
        builder: (context, snapshot) {
          final packageInfo = snapshot.data;
          final version = packageInfo == null
              ? (snapshot.hasError ? 'Indisponível' : 'Carregando…')
              : '${packageInfo.version} (build ${packageInfo.buildNumber})';
          return LegalDocumentSection(title: 'Versão', body: version);
        },
      ),
      const LegalDocumentSection(
        title: 'Tecnologia',
        body: 'Desenvolvido com Flutter e Dart para oferecer uma experiência rápida e consistente em diferentes plataformas.',
      ),
      const LegalDocumentSection(
        title: 'Armazenamento',
        body: 'Sem conta, os dados ficam neste aparelho. Ao entrar, você usa um espaço separado com sincronização pelo Firebase.',
      ),
      const LegalDocumentSection(
        title: 'Privacidade',
        body: 'Anexos, carrinhos e lembretes ficam no aparelho, mesmo com uma conta conectada.',
      ),
      const LegalDocumentSection(
        title: 'Compatibilidade',
        body: 'Android e iOS. Os lembretes dependem da permissão de notificações.',
      ),
    ],
  );
}
