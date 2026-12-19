# Atomic Design no Soma

As páginas ficam em `lib/features` e importam `package:soma/design/ui.dart`.
Antes de criar um componente, procure uma variante existente.

- `tokens/` define cores (InkTone e Palette), texto (Type, TypeSize e Weight), espaçamento (Gap e Pad), dimensões (Dim), cantos (Corners), bordas (Lines), movimento (Motion) e ícones (Symbols).
- `atoms/` reúne elementos como AppText, Mark e StatusMark.
- `molecules/` combina átomos em campos, botões, linhas, painéis e células de calendário.
- `organisms/` monta seções como PageHeader, TabBarMenu, Entries e Summary.
- `templates/` organiza páginas e folhas modais com PageFrame e sheet.

Dentro do design system, importe as camadas inferiores diretamente para evitar ciclos. Use `foundation.dart` para tokens e átomos. Mantenha o estado de negócio nas funcionalidades e passe dados e callbacks aos componentes.

Cadastre novos ícones HugeIcons em `tokens/icons.dart` e renderize com Mark. Use o tema único de `theme.dart` com o fundo `InkTone.canvas` e prefira as cores semânticas de Palette nos componentes.

Execute `flutter analyze` e `flutter test`. O teste em `test/design_test.dart` detecta alguns usos diretos de estilos e controles fora do design system.
