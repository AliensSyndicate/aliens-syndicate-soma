# Soma — Calendário de Contas

## Proposta para o teste USB

O diretório inicial não contém aplicativo ou APK. O aparelho identificado é um Samsung SM-G973F, Android 12, arm64. Testar com dados temporários isolados sem criar movimentações na base pessoal.

### Decisões do documento v1

- Flutter para Android e iOS, textos em português brasileiro, Hugeicons, fonte Nunito, destaques #93D333, #49C0F8 e #CE82FF e tema único com fundo #131F24.
- Hive como fonte da interface. Receita e despesa são previsões até que haja recebimento ou pagamento. Nunca exibir saldo bancário.
- Dividir lib em app (composição e navegação), design (tokens, átomos, moléculas, organismos e modelos de página) e features (domínio, persistência e interfaces por área).
- Dinheiro em centavos inteiros, por moeda. Série com data de origem, periodicidade, limite opcional e exceções por ocorrência. Identidade estável por série e índice. Movimentos parciais datados, independentes. Parcelas com resto distribuído em ordem. Resultado realizado pela data do movimento, projeção pelo realizado mais o restante previsto no mês. Calendário por vencimento.
- Repositório local com gravação antes da atualização da tela. Carrinho em memória. Calculadoras independentes. Confirmação editável antes de gravar. Cálculos determinísticos.
- A futura integração Firebase deve isolar dados por UID, manter perfil em users/{uid}, restringir as regras ao proprietário e registrar versões, exclusões e operações idempotentes. Antes de ativar a sincronização definir como resolver conflitos e migrar dados locais. Nenhum envio automático nesta validação.
- Assistente atrás de um contrato de interpretação sem acesso de escrita. Definir versão, quantização, distribuição e orçamento de memória do Qwen com benchmarks. Decidir voz, leitura local de documentos, respostas faladas, anexos e perfis antes de ativá-los.

### Propostas a validar

Identificador de teste com.alienssyndicate.soma, cinco destinos compactos, fonte Nunito, calendário do mês com marcadores e resumo na Home. Validar tokens e disposição no celular. Para financiamento exigir seleção explícita do sistema, sem assumir um padrão.

### Critérios de verificação

1. Análise estática sem erros, testes de centavos, parcelas, recorrências no fim de mês, pagamentos, totais, projeções, descontos, carrinho e persistência após reabertura.
2. Testar navegação, estados vazios, cancelamento, confirmação, tema, largura reduzida e fonte ampliada.
3. Instalar e abrir no aparelho por USB, validar interações reais e examinar erros do processo. Conservar os dados do usuário e distinguir testes físicos de testes automatizados locais.
4. Validar separadamente iOS, permissões, autenticação, regras, conflitos, inferência e desempenho quando disponíveis. A compilação Android não valida esses itens.
