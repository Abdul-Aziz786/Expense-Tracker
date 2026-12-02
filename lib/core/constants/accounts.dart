import 'package:expense_manager/core/constants/enums.dart';
import 'package:expense_manager/core/utils.dart';

/// Immutable definition of a built-in account for a new owner.
class DefaultAccountSpec {
  const DefaultAccountSpec({
    required this.name,
    required this.type,
    required this.isDefault,
  });

  final String name;
  final AccountType type;
  final bool isDefault;
}

/// Built-in accounts use deterministic ids so another device for the same owner
/// can merge customised defaults instead of pushing a pristine set over them.
/// The unscoped ids are legacy: a signed-in owner gets ids derived from its
/// user id, because cloud row ids are globally unique and RLS forbids one
/// account from updating another account's row (spec §20).
const defaultAccountSpecs = <DefaultAccountSpec>[
  DefaultAccountSpec(name: 'Cash', type: AccountType.cash, isDefault: true),
  DefaultAccountSpec(
    name: 'Bank Account',
    type: AccountType.bank,
    isDefault: false,
  ),
  DefaultAccountSpec(
    name: 'Credit Card',
    type: AccountType.creditCard,
    isDefault: false,
  ),
  DefaultAccountSpec(
    name: 'Wallet',
    type: AccountType.wallet,
    isDefault: false,
  ),
  DefaultAccountSpec(
    name: 'Savings Account',
    type: AccountType.savings,
    isDefault: false,
  ),
];

/// Ids used by guests, local-only databases and the v3 currency migration.
final defaultAccountIds = defaultAccountSpecs
    .map((spec) => AppUtils.stableId('default-account:${spec.name}'))
    .toSet();

/// Cloud row ids must be unique across all users. Scoping by owner prevents a
/// second account's defaults from colliding with rows already owned by another
/// user, which RLS would reject on upsert.
String defaultAccountIdFor(String owner, String name) => owner == 'local'
    ? AppUtils.stableId('default-account:$name')
    : AppUtils.stableId('default-account:$owner:$name');

Set<String> defaultAccountIdsFor(String owner) => defaultAccountSpecs
    .map((spec) => defaultAccountIdFor(owner, spec.name))
    .toSet();
