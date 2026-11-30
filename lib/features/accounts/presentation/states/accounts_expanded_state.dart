import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_pocket/core/cache/cache_keys.dart';
import 'package:pixel_pocket/core/cache/cache_store.dart';

class AccountsExpandedNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref
          .watch(cacheStoreProvider)
          .readJson(CacheKeys.accountsExpanded)?['expanded'] ==
      true;

  Future<void> toggle() async {
    state = !state;
    await ref.read(cacheStoreProvider).writeJson(CacheKeys.accountsExpanded, {
      'expanded': state,
    });
  }
}

final accountsExpandedProvider =
    NotifierProvider<AccountsExpandedNotifier, bool>(
      AccountsExpandedNotifier.new,
    );
