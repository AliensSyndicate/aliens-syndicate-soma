import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../design/ui.dart';
import 'settings_page.dart';

const termsTitle = 'Termos de uso';
const somaUrl = 'https://alienssyndicate.com/apps/soma';

void openLegal(BuildContext context, {required bool terms}) {
  openSettingsChild(
    context,
    terms ? termsTitle : S.privacy,
    LegalDocument(terms ? 'terms' : 'policy'),
  );
}

class LegalDocument extends StatefulWidget {
  final String slug;
  const LegalDocument(this.slug, {super.key});

  @override
  State<LegalDocument> createState() => _LegalDocumentState();
}

class _LegalDocumentState extends State<LegalDocument> {
  late final document = load();

  Future<dom.Document> load() async {
    final slug = widget.slug;
    try {
      final response = await http
          .get(Uri.parse('$somaUrl/$slug'))
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final doc = parse(utf8.decode(response.bodyBytes));
        // O Hosting também responde 200 para a página de erro do site.
        final title = slug == 'terms' ? termsTitle : S.privacy;
        if (doc.querySelector('h1')?.text.trim().toLowerCase() ==
                title.toLowerCase() &&
            doc.querySelector('main section h2') != null &&
            doc.querySelector('.intro') != null) {
          return doc;
        }
      }
    } catch (_) {
      // Os documentos também acompanham o app para leitura sem rede.
    }
    return parse(await rootBundle.loadString('assets/legal/$slug.html'));
  }

  Future<void> follow(String href) async {
    if (href == '/apps/soma/policy' || href == '/apps/soma/terms') {
      openLegal(context, terms: href.endsWith('/terms'));
      return;
    }
    final uri = Uri.parse(somaUrl).resolve(href);
    if (uri.scheme != 'mailto' &&
        !(uri.scheme == 'https' && uri.host == 'alienssyndicate.com')) {
      return;
    }
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (mounted) {
      message(
        context,
        'Não foi possível abrir o link.',
        status: MessageStatus.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dom.Document>(
    future: document,
    builder: (context, snapshot) {
      final doc = snapshot.data;
      if (doc == null) {
        return snapshot.hasError
            ? const AppText('Não foi possível carregar o documento.')
            : const Center(child: LoadingIndicator());
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label(context, doc.querySelector('.updated')?.text ?? ''),
          const SizedBox(height: Gap.l),
          AppText(doc.querySelector('.intro')!.text),
          for (final section in doc.querySelectorAll('main section')) ...[
            const SizedBox(height: Gap.xxl),
            AppText(section.querySelector('h2')?.text ?? '', style: Type.lead),
            for (final block in section.querySelectorAll('p, li')) ...[
              const SizedBox(height: Gap.s),
              label(
                context,
                '${block.localName == "li" ? "• " : ""}${block.text.trim()}',
              ),
            ],
            for (final link in section.querySelectorAll('a[href]'))
              Align(
                alignment: Alignment.centerLeft,
                child: textAction(
                  title: link.text,
                  onPressed: () => follow(link.attributes['href']!),
                ),
              ),
          ],
          const SizedBox(height: Gap.xxl),
        ],
      );
    },
  );
}
