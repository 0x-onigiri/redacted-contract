module redacted::service;

use sui::balance::{Self, Balance};
use sui::coin::{Self, Coin};
use sui::sui::SUI;

// === Imports ===

// === Structs ===

public struct AdminCap has key, store {
    id: UID,
}

public struct Service has key {
    id: UID,
    balance: Balance<SUI>,
}

// === Init Function ===

fun init(ctx: &mut TxContext) {
    transfer::public_transfer(
        AdminCap {
            id: object::new(ctx),
        },
        ctx.sender(),
    );
    transfer::share_object(Service {
        id: object::new(ctx),
        balance: balance::zero(),
    });
}

// === Admin Functions ===

public fun withdraw_all(self: &mut Service, _: &AdminCap, ctx: &mut TxContext): Coin<SUI> {
    coin::from_balance(self.balance.withdraw_all(), ctx)
}

// === Package Functions ===

public(package) fun uid_mut(self: &mut Service): &mut UID {
    &mut self.id
}

public(package) fun balance_mut(self: &mut Service): &mut Balance<SUI> {
    &mut self.balance
}
