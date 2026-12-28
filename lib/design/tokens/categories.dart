import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'icons.dart';

typedef CategoryItem = (String name, Glyph icon, Color color);
typedef CategoryGroup = (String title, List<CategoryItem> items);

const expenseGroups = <CategoryGroup>[
  (
    'Moradia',
    [
      ('Aluguel', HugeIcons.strokeRoundedHome03, Color(0xFF94DB70)),
      ('Condomínio', HugeIcons.strokeRoundedBuilding01, Color(0xFF7075DB)),
      ('IPTU', HugeIcons.strokeRoundedInvoice, Color(0xFF70DB8B)),
      ('Energia elétrica', HugeIcons.strokeRoundedFlash, Color(0xFFAA70DB)),
      ('Água', HugeIcons.strokeRoundedDroplet, Color(0xFF70DBCA)),
      ('Gás', HugeIcons.strokeRoundedFire, Color(0xFFDB70CE)),
      ('Internet', HugeIcons.strokeRoundedWifi01, Color(0xFF70AFDB)),
      (
        'Manutenção residencial',
        HugeIcons.strokeRoundedHammer,
        Color(0xFF8FDB70),
      ),
    ],
  ),
  (
    'Alimentação',
    [
      (
        'Supermercado',
        HugeIcons.strokeRoundedShoppingCart01,
        Color(0xFF7070DB),
      ),
      ('Restaurante', HugeIcons.strokeRoundedRestaurant01, Color(0xFF70DB90)),
      ('Delivery', HugeIcons.strokeRoundedDeliveryBox01, Color(0xFFAF70DB)),
      ('Padaria', HugeIcons.strokeRoundedBread01, Color(0xFF70DBCE)),
      ('Feira', HugeIcons.strokeRoundedShoppingBasket01, Color(0xFFDB70C9)),
    ],
  ),
  (
    'Transporte',
    [
      ('Combustível', HugeIcons.strokeRoundedFuelStation, Color(0xFF70AADB)),
      ('Estacionamento', HugeIcons.strokeRoundedGarage, Color(0xFF8BDB70)),
      ('Pedágio', HugeIcons.strokeRoundedRoute01, Color(0xFF7570DB)),
      ('Transporte público', HugeIcons.strokeRoundedBus01, Color(0xFF70DB94)),
      (
        'Transporte por aplicativo',
        HugeIcons.strokeRoundedTaxi,
        Color(0xFFB370DB),
      ),
      (
        'Manutenção veicular',
        HugeIcons.strokeRoundedWrench01,
        Color(0xFF70DBD3),
      ),
      ('IPVA', HugeIcons.strokeRoundedCar01, Color(0xFFDB70C5)),
      ('Licenciamento', HugeIcons.strokeRoundedIdCard, Color(0xFF70A5DB)),
      ('Seguro veicular', HugeIcons.strokeRoundedShield01, Color(0xFF86DB70)),
    ],
  ),
  (
    'Saúde',
    [
      ('Plano de saúde', HugeIcons.strokeRoundedHospital01, Color(0xFF7970DB)),
      ('Farmácia', HugeIcons.strokeRoundedPill, Color(0xFF70DB99)),
      (
        'Consultas médicas',
        HugeIcons.strokeRoundedStethoscope,
        Color(0xFFB870DB),
      ),
      ('Exames', HugeIcons.strokeRoundedMicroscope, Color(0xFF70DBD7)),
      ('Odontologia', HugeIcons.strokeRoundedSmile, Color(0xFFDB70C0)),
      ('Terapia', HugeIcons.strokeRoundedBrain, Color(0xFF70A1DB)),
    ],
  ),
  (
    'Educação',
    [
      ('Escola', HugeIcons.strokeRoundedSchool01, Color(0xFF82DB70)),
      ('Faculdade', HugeIcons.strokeRoundedGraduationScroll, Color(0xFF7E70DB)),
      ('Cursos', HugeIcons.strokeRoundedCertificate02, Color(0xFF70DB9D)),
      ('Material escolar', HugeIcons.strokeRoundedPencil, Color(0xFFBD70DB)),
      ('Livros', HugeIcons.strokeRoundedBookOpen01, Color(0xFF70DBDB)),
    ],
  ),
  (
    'Lazer',
    [
      ('Cinema', HugeIcons.strokeRoundedTv01, Color(0xFFDB70BC)),
      ('Eventos', HugeIcons.strokeRoundedTicket01, Color(0xFF709CDB)),
      ('Viagens', HugeIcons.strokeRoundedAirplane01, Color(0xFF7DDB70)),
      ('Jogos', HugeIcons.strokeRoundedGameController01, Color(0xFF8370DB)),
      ('Streaming', HugeIcons.strokeRoundedPlayCircle, Color(0xFF70DBA2)),
      ('Passeios', HugeIcons.strokeRoundedMap, Color(0xFFC170DB)),
    ],
  ),
  (
    'Pessoal',
    [
      ('Vestuário', HugeIcons.strokeRoundedShirt01, Color(0xFF70D6DB)),
      ('Calçados', HugeIcons.strokeRoundedSneaker, Color(0xFFDB70B7)),
      ('Higiene pessoal', HugeIcons.strokeRoundedShowerHead, Color(0xFF7098DB)),
      ('Beleza', HugeIcons.strokeRoundedPerfume, Color(0xFF79DB70)),
      ('Academia', HugeIcons.strokeRoundedDumbbell01, Color(0xFF8770DB)),
    ],
  ),
  (
    'Animais',
    [
      (
        'Alimentação animal',
        HugeIcons.strokeRoundedShoppingBag02,
        Color(0xFF70DBA6),
      ),
      ('Veterinário', HugeIcons.strokeRoundedDoctor02, Color(0xFFC670DB)),
      ('Pet shop', HugeIcons.strokeRoundedPawPrint, Color(0xFF70D2DB)),
    ],
  ),
  (
    'Tecnologia',
    [
      ('Eletrônicos', HugeIcons.strokeRoundedLaptop, Color(0xFFDB70B2)),
      ('Telefonia', HugeIcons.strokeRoundedTelephone, Color(0xFF7093DB)),
      ('Software', HugeIcons.strokeRoundedSoftware, Color(0xFF74DB70)),
      (
        'Serviços digitais',
        HugeIcons.strokeRoundedCloudServer,
        Color(0xFF8C70DB),
      ),
    ],
  ),
  (
    'Financeiro',
    [
      (
        'Cartão de crédito',
        HugeIcons.strokeRoundedCreditCard,
        Color(0xFF70B8DB),
      ),
      ('Contabilidade', HugeIcons.strokeRoundedFile01, Color(0xFF8EDB70)),
      ('Empréstimos', HugeIcons.strokeRoundedHandCoins, Color(0xFF70DBAB)),
      ('Financiamentos', HugeIcons.strokeRoundedMoney03, Color(0xFFCA70DB)),
      ('Tarifas bancárias', HugeIcons.strokeRoundedBank, Color(0xFF70CDDB)),
      ('Juros', HugeIcons.strokeRoundedPercent, Color(0xFFDB70AE)),
      ('Multas', HugeIcons.strokeRoundedAlert01, Color(0xFF708FDB)),
      ('Impostos', HugeIcons.strokeRoundedCalculator01, Color(0xFF70DB71)),
    ],
  ),
  (
    'Outros',
    [
      ('Documentos', HugeIcons.strokeRoundedFileValidation, Color(0xFF70A0DB)),
      ('Presentes', HugeIcons.strokeRoundedGift, Color(0xFF9070DB)),
      ('Doações', HugeIcons.strokeRoundedHeart, Color(0xFF70DBB0)),
      ('Seguros', HugeIcons.strokeRoundedShieldCheck, Color(0xFFCF70DB)),
      (
        'Outros',
        HugeIcons.strokeRoundedMoreHorizontalCircle01,
        Color(0xFF94A3B8),
      ),
    ],
  ),
];

const incomeGroups = <CategoryGroup>[
  (
    '',
    [
      ('Salário', HugeIcons.strokeRoundedWallet02, Color(0xFF70C9DB)),
      ('Décimo terceiro', HugeIcons.strokeRoundedCalendar03, Color(0xFFDB70A9)),
      ('Férias', HugeIcons.strokeRoundedBeach, Color(0xFF708ADB)),
      ('Freelance', HugeIcons.strokeRoundedLaptop, Color(0xFF70DB76)),
      ('Comissões', HugeIcons.strokeRoundedCoins01, Color(0xFF9570DB)),
      ('Bonificações', HugeIcons.strokeRoundedMedal01, Color(0xFF70DBB4)),
      ('Aposentadoria', HugeIcons.strokeRoundedAward01, Color(0xFFD370DB)),
      ('Pensão', HugeIcons.strokeRoundedUsers, Color(0xFF70C4DB)),
      ('Benefícios', HugeIcons.strokeRoundedGift, Color(0xFFDB70A5)),
      ('Aluguel recebido', HugeIcons.strokeRoundedHome03, Color(0xFF7086DB)),
      ('Rendimentos', HugeIcons.strokeRoundedChart, Color(0xFF70DB7A)),
      ('Dividendos', HugeIcons.strokeRoundedCoins02, Color(0xFF9970DB)),
      ('Venda de bens', HugeIcons.strokeRoundedTag01, Color(0xFF70DBB9)),
      ('Reembolso', HugeIcons.strokeRoundedUndo, Color(0xFFD870DB)),
      ('Cashback', HugeIcons.strokeRoundedCashback, Color(0xFF70BFDB)),
      ('Ajuda de custo', HugeIcons.strokeRoundedMoneyBag02, Color(0xFF70DBA0)),
    ],
  ),
];

/// Cor cadastrada da categoria; nome fora da lista recebe uma cor fixa pelo texto.
Color categoryColor(String name) {
  for (final item in [...expenseGroups, ...incomeGroups].expand((g) => g.$2)) {
    if (item.$1 == name) return item.$3;
  }
  final seed = name.codeUnits.fold(0, (a, c) => (a * 31 + c) & 0x7fffffff);
  return HSLColor.fromAHSL(
    1,
    100 + (seed * 137.508) % 240,
    0.6,
    0.65,
  ).toColor();
}

Glyph? categoryGlyph(String name) {
  for (final group in [...expenseGroups, ...incomeGroups]) {
    for (final item in group.$2) {
      if (item.$1 == name) return item.$2;
    }
  }
  return null;
}
