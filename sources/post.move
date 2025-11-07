module redacted::post;

// === Imports ===

use std::string::String;
use sui::{
    balance::{Self, Balance},
    coin::{Self, Coin},
    derived_object,
    event,
    sui::SUI,
};
use redacted::{
    service::{Service},
    user::{User},
};

// === Errors ===

const EInvalidFee: u64 = 0;
const ENoAccess: u64 = 1;
const ENotPostOwner: u64 = 2;
const EInvalidSupply: u64 = 3;
const ESoldOut: u64 = 4;

// === Constants ===

const FEE_PERCENT: u64 = 5;
const PERCENT_BASE: u64 = 100;

// === Structs ===

public struct Post has key {
    id: UID,
    owner: address,
    user_id: ID,
    fee: u64,
    supply_cap: Option<u64>,
    sold: u64,
    public_content: String,
    encrypted_content: vector<u8>,
    balance: Balance<SUI>,
}

public struct Receipt has key {
    id: UID,
    post_id: ID,
}

// === Events ===

public struct PostCreatedEvent has copy, drop, store {
    post_id: ID,
    user_id: ID,
    owner: address,
    fee: u64,
    public_content: String,
    supply_cap: Option<u64>,
}

public struct PostSaleEvent has copy, drop, store {
    post_id: ID,
    owner: address,
    purchaser: address,
    total_paid: u64,
    service_fee: u64,
    owner_payout: u64,
    sold: u64,
}

// === Public Functions ===

public fun create(
    user: &mut User,
    fee: u64,
    supply_cap: Option<u64>,
    public_content: String,
    encrypted_content: vector<u8>,
    ctx: &mut TxContext,
): Post {
    if (supply_cap.is_some()) {
        let cap = supply_cap.borrow();
        assert!(*cap > 0, EInvalidSupply);
    };

    let counter = user.post_counter();
    let post = Post {
        id: derived_object::claim(user.uid_mut(), counter),
        owner: ctx.sender(),
        user_id: object::id(user),
        fee,
        supply_cap,
        sold: 0,
        public_content,
        encrypted_content,
        balance: balance::zero(),
    };

    user.increment_post_counter();

    event::emit(PostCreatedEvent {
        post_id: object::id(&post),
        user_id: post.user_id,
        owner: post.owner,
        fee: post.fee,
        public_content,
        supply_cap: post.supply_cap,
    });

    post
}

public fun purchase(
    self: &mut Post,
    mut fee: Coin<SUI>,
    service: &mut Service,
    ctx: &mut TxContext,
): Receipt {
    assert!(&fee.value() == self.fee, EInvalidFee);
    
    if (self.supply_cap.is_some()) {
        let cap = self.supply_cap.borrow();
        assert!(self.sold < *cap, ESoldOut);
    };
    self.sold = self.sold + 1;

    let service_fee_amount = calc_fee(self.fee);
    if (service_fee_amount > 0) {
        let service_fee = fee.split(service_fee_amount, ctx);
        service.balance_mut().join(service_fee.into_balance());
    };

    event::emit(PostSaleEvent {
        post_id: object::id(self),
        owner: self.owner,
        purchaser: ctx.sender(),
        total_paid: self.fee,
        service_fee: service_fee_amount,
        owner_payout: fee.value(),
        sold: self.sold,
    });

    self.balance.join(fee.into_balance());

    Receipt {
        id: object::new(ctx),
        post_id: object::id(self),
    }
}

public fun share(self: Post) {
    transfer::share_object(self);
}

public fun transfer_receipt(receipt: Receipt, to: address) {
    transfer::transfer(receipt, to);
}

public fun withdraw(self: &mut Post, ctx: &mut TxContext): Coin<SUI> {
    assert!(self.owner == ctx.sender(), ENotPostOwner);
    coin::from_balance(self.balance.withdraw_all(), ctx)
}

//////////////////////////////////////////////////////////
/// Access control

fun check_policy(id: vector<u8>, self: &Post, receipt: &Receipt): bool {
    if (object::id(self) != receipt.post_id) {
        return false
    };

    let namespace = self.id.to_bytes();
    let mut i = 0;
    if (namespace.length() > id.length()) {
        return false
    };
    while (i < namespace.length()) {
        if (namespace[i] != id[i]) {
            return false
        };
        i = i + 1;
    };

    true
}

entry fun seal_approve(id: vector<u8>, self: &Post, receipt: &Receipt) {
    assert!(check_policy(id, self, receipt), ENoAccess);
}

// === Private Functions ===

fun calc_fee(total_value: u64): u64 {
    (total_value * FEE_PERCENT) / PERCENT_BASE
}
