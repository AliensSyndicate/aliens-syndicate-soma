/// Dados fictícios só para validar layout (membros no mapa e notificações de
/// exemplo). Desligado por padrão; ligue em uma execução de desenvolvimento com
/// `--dart-define=LAYOUT_SAMPLES=true`. Nunca é ativado em builds de produção.
const bool kLayoutSamples = bool.fromEnvironment('LAYOUT_SAMPLES');
