import '../../design/ui.dart';
import 'calculations.dart';

abstract final class Copy {
  static const descriptions = [
    'Descubra se uma promoção realmente vale a pena.',
    'Simule parcelas e descubra quanto você pagará de juros.',
    'Compare as formas de pagamento e descubra qual compensa mais.',
    'Descubra qual item sai mais barato por unidade.',
    'Calcule o preço do litro, os litros ou o total.',
  ];
  static const fields = {
    Input.unit: 'Valor por unidade',
    Input.count: 'Quantidade',
    Input.total: 'Valor esperado',
    Input.offer: 'Valor total promocional',
    Input.cash: S.cash,
    Input.payment: S.partPrice,
    Input.principal: 'Valor financiado',
    Input.rate: 'Taxa de juros (%)',
  };
  static const unitPrice = 'Valor unitário',
      finalPrice = 'Valor final',
      addToEntries = 'Adicionar aos lançamentos',
      fuelEntry = 'Combustível',
      fuelPrompt = 'Preencha dois campos e o terceiro é calculado.';
  static const addToCart = 'Incluir no carrinho',
      discountItem = 'Item com desconto',
      noCarts = 'Nenhum carrinho cadastrado',
      addFailed = 'Não foi possível incluir no carrinho.';
  static String addedTo(String cart) => 'Incluído em $cart';
  static const itemPrice = 'Preço',
      addItem = 'Adicionar item',
      removeItem = 'Remover item',
      sameUnit = 'Use a mesma unidade em todos os itens (un, g, ml).',
      comparePrompt = 'Informe quantidade e preço de pelo menos dois itens.',
      cheapest = 'Mais barato',
      tie = 'Mesmo preço por unidade';
  static String cheapestItem(int n) => 'O item $n é o mais barato';
  static const parts = 'Quantidade de parcelas',
      financed = 'Valor total parcelado',
      periods = ['Mensal', 'Anual'],
      name = 'Nome da simulação (opcional)',
      clear = 'Limpar',
      auto = 'Calculado automaticamente',
      range = 'De 2 a 120',
      invalid =
          'Confira os valores. A quantidade deve ser inteira e os campos precisam ser compatíveis.',
      invalidLoan =
          'Confira os valores e a taxa. Informe de 2 a 120 parcelas compatíveis com o financiamento.',
      recent = 'Recentes',
      save = 'Salvar simulação',
      update = 'Atualizar simulação',
      another = 'Salvar como nova simulação',
      saved = 'Simulação salva com sucesso.',
      remove = 'Excluir esta simulação?',
      removed = 'Simulação excluída.',
      failed = 'Não foi possível alterar as simulações.',
      changed =
          'O cálculo mudou desde o salvamento. O resultado original foi preservado.';
  static const price =
          'Sistema Price · Parcelas mensais fixas ao fim de cada mês.',
      note =
          'Simulação estimada. Tarifas, seguros, impostos e outros encargos podem alterar o custo final.',
      pay = 'Total a pagar',
      interest = 'Total de juros¹',
      monthly = 'Taxa mensal',
      annual = 'Taxa anual equivalente',
      increase = 'Acréscimo',
      discount = 'Desconto real',
      saving = 'Economia total',
      extra = 'Custo adicional',
      difference = 'Diferença por unidade',
      offerUnit = 'Preço promocional por unidade',
      cost = 'Entenda o custo da operação';
  static String explanation(int count, String value) =>
      'Ao final das $count parcelas, você terá pago $value além do valor financiado.\n¹ Esse valor corresponde aos juros se não houver outros encargos.';
  static String adjustment(String value) =>
      'O total inclui um ajuste de $value por arredondamento das parcelas.';
  static String title(String amount, int count) => '$amount em $count parcelas';
  static String offer(String original, String price) =>
      'De $original por $price';
  static String options(String cash, String parts) =>
      '$cash à vista ou $parts parcelado';
  static String summary(String amount, int count, String payment) =>
      '$amount · ${count}x de $payment';
  static const start = 'Vamos comparar?',
      prompt =
          'Informe os valores que você conhece para descobrir se a promoção vale a pena.',
      equal = 'Mesmo preço',
      sameOffer =
          'O valor da promoção é igual ao preço normal. Não há economia financeira nesta oferta.',
      samePayment =
          'O pagamento à vista e o parcelado possuem o mesmo custo total. Não há diferença financeira entre as opções considerando os valores informados.',
      good = 'Vale a pena!',
      bad = 'Sai mais caro',
      cashWins = 'À vista sai mais barato',
      partsWin = 'Parcelado sai mais barato',
      nominal = 'Comparação dos valores nominais informados.',
      delta = 'Diferença em reais',
      percent = 'Diferença percentual';
  static String benefit(String value, String percent) =>
      'Você economiza $value nesta compra, equivalente a $percent do valor original.';
  static String loss(String value) =>
      'Esta oferta custa $value a mais do que comprar a mesma quantidade pelo preço normal.';
  static String cash(String value) =>
      'Pagando à vista, você economiza $value em comparação com o parcelamento.';
  static String installments(String value) =>
      'Nesta oferta, o pagamento parcelado custa $value a menos do que o pagamento à vista.';
}
