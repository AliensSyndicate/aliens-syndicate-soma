import 'package:hugeicons/hugeicons.dart';

import 'icons.dart';

typedef CategoryItem = (String name, Glyph icon);
typedef CategoryGroup = (String title, List<CategoryItem> items);

/// Categorias de despesa, agrupadas.
const expenseGroups = <CategoryGroup>[
  (
    'Moradia',
    [
      ('Aluguel', HugeIcons.strokeRoundedHome03),
      ('Condomínio', HugeIcons.strokeRoundedBuilding01),
      ('IPTU', HugeIcons.strokeRoundedInvoice),
      ('Energia elétrica', HugeIcons.strokeRoundedFlash),
      ('Água', HugeIcons.strokeRoundedDroplet),
      ('Gás', HugeIcons.strokeRoundedFire),
      ('Internet', HugeIcons.strokeRoundedWifi01),
      ('Manutenção residencial', HugeIcons.strokeRoundedHammer),
    ],
  ),
  (
    'Alimentação',
    [
      ('Supermercado', HugeIcons.strokeRoundedShoppingCart01),
      ('Restaurante', HugeIcons.strokeRoundedRestaurant01),
      ('Delivery', HugeIcons.strokeRoundedDeliveryBox01),
      ('Padaria', HugeIcons.strokeRoundedBread01),
      ('Feira', HugeIcons.strokeRoundedShoppingBasket01),
    ],
  ),
  (
    'Transporte',
    [
      ('Combustível', HugeIcons.strokeRoundedFuelStation),
      ('Estacionamento', HugeIcons.strokeRoundedGarage),
      ('Pedágio', HugeIcons.strokeRoundedRoute01),
      ('Transporte público', HugeIcons.strokeRoundedBus01),
      ('Transporte por aplicativo', HugeIcons.strokeRoundedTaxi),
      ('Manutenção veicular', HugeIcons.strokeRoundedWrench01),
      ('IPVA', HugeIcons.strokeRoundedCar01),
      ('Licenciamento', HugeIcons.strokeRoundedIdCard),
      ('Seguro veicular', HugeIcons.strokeRoundedShield01),
    ],
  ),
  (
    'Saúde',
    [
      ('Plano de saúde', HugeIcons.strokeRoundedHospital01),
      ('Farmácia', HugeIcons.strokeRoundedPill),
      ('Consultas médicas', HugeIcons.strokeRoundedStethoscope),
      ('Exames', HugeIcons.strokeRoundedMicroscope),
      ('Odontologia', HugeIcons.strokeRoundedSmile),
      ('Terapia', HugeIcons.strokeRoundedBrain),
    ],
  ),
  (
    'Educação',
    [
      ('Escola', HugeIcons.strokeRoundedSchool01),
      ('Faculdade', HugeIcons.strokeRoundedGraduationScroll),
      ('Cursos', HugeIcons.strokeRoundedCertificate02),
      ('Material escolar', HugeIcons.strokeRoundedPencil),
      ('Livros', HugeIcons.strokeRoundedBookOpen01),
    ],
  ),
  (
    'Lazer',
    [
      ('Cinema', HugeIcons.strokeRoundedTv01),
      ('Eventos', HugeIcons.strokeRoundedTicket01),
      ('Viagens', HugeIcons.strokeRoundedAirplane01),
      ('Jogos', HugeIcons.strokeRoundedGameController01),
      ('Streaming', HugeIcons.strokeRoundedPlayCircle),
      ('Passeios', HugeIcons.strokeRoundedMap),
    ],
  ),
  (
    'Pessoal',
    [
      ('Vestuário', HugeIcons.strokeRoundedShirt01),
      ('Calçados', HugeIcons.strokeRoundedSneaker),
      ('Higiene pessoal', HugeIcons.strokeRoundedShowerHead),
      ('Beleza', HugeIcons.strokeRoundedPerfume),
      ('Academia', HugeIcons.strokeRoundedDumbbell01),
    ],
  ),
  (
    'Animais',
    [
      ('Alimentação animal', HugeIcons.strokeRoundedShoppingBag02),
      ('Veterinário', HugeIcons.strokeRoundedDoctor02),
      ('Pet shop', HugeIcons.strokeRoundedPawPrint),
    ],
  ),
  (
    'Tecnologia',
    [
      ('Eletrônicos', HugeIcons.strokeRoundedLaptop),
      ('Telefonia', HugeIcons.strokeRoundedTelephone),
      ('Software', HugeIcons.strokeRoundedSoftware),
      ('Serviços digitais', HugeIcons.strokeRoundedCloudServer),
    ],
  ),
  (
    'Financeiro',
    [
      ('Empréstimos', HugeIcons.strokeRoundedHandCoins),
      ('Financiamentos', HugeIcons.strokeRoundedMoney03),
      ('Tarifas bancárias', HugeIcons.strokeRoundedBank),
      ('Juros', HugeIcons.strokeRoundedPercent),
      ('Multas', HugeIcons.strokeRoundedAlert01),
      ('Impostos', HugeIcons.strokeRoundedCalculator01),
    ],
  ),
  (
    'Outros',
    [
      ('Presentes', HugeIcons.strokeRoundedGift),
      ('Doações', HugeIcons.strokeRoundedHeart),
      ('Seguros', HugeIcons.strokeRoundedShieldCheck),
    ],
  ),
];

/// Categorias de receita, sem grupos.
const incomeGroups = <CategoryGroup>[
  (
    '',
    [
      ('Salário', HugeIcons.strokeRoundedWallet02),
      ('Décimo terceiro', HugeIcons.strokeRoundedCalendar03),
      ('Férias', HugeIcons.strokeRoundedBeach),
      ('Freelance', HugeIcons.strokeRoundedLaptop),
      ('Comissões', HugeIcons.strokeRoundedCoins01),
      ('Bonificações', HugeIcons.strokeRoundedMedal01),
      ('Aposentadoria', HugeIcons.strokeRoundedAward01),
      ('Pensão', HugeIcons.strokeRoundedUsers),
      ('Benefícios', HugeIcons.strokeRoundedGift),
      ('Aluguel recebido', HugeIcons.strokeRoundedHome03),
      ('Rendimentos', HugeIcons.strokeRoundedChart),
      ('Dividendos', HugeIcons.strokeRoundedCoins02),
      ('Venda de bens', HugeIcons.strokeRoundedTag01),
      ('Reembolso', HugeIcons.strokeRoundedUndo),
      ('Cashback', HugeIcons.strokeRoundedCashback),
    ],
  ),
];

/// Ícone de uma categoria padrão, pelo nome, em qualquer tipo.
Glyph? categoryGlyph(String name) {
  for (final group in [...expenseGroups, ...incomeGroups]) {
    for (final item in group.$2) {
      if (item.$1 == name) return item.$2;
    }
  }
  return null;
}
