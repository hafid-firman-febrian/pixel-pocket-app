class AccountModel {
  final int id;
  final String name;
  final String? color;
  final double openingBalance;
  final bool isArchived;
  final bool isSavings;

  const AccountModel({
    required this.id,
    required this.name,
    this.color,
    this.openingBalance = 0,
    this.isArchived = false,
    this.isSavings = false,
  });
}
