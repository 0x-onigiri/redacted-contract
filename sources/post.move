module redacted::post;

use redacted::receipt::{Self, Receipt};
use redacted::service::Service;
use redacted::user::User;
use std::string::String;
use sui::balance::{Self, Balance};
use sui::coin::{Self, Coin};
use sui::derived_object;
use sui::event;
use sui::sui::SUI;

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
    user_id: ID,
    fee: u64,
    supply_cap: PostSupplyCap,
    sold: u64,
    public_content: String,
    encrypted_content: vector<u8>,
    balance: Balance<SUI>,
}

public enum PostSupplyCap has copy, drop, store {
    Capped(u64),
    Uncapped,
}
// === Events ===

public struct PostCreatedEvent has copy, drop, store {
    post_id: ID,
    user_id: ID,
    fee: u64,
    public_content: String,
    supply_cap: PostSupplyCap,
}

public struct PostSaleEvent has copy, drop, store {
    post_id: ID,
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
    supply_cap: PostSupplyCap,
    public_content: String,
    encrypted_content: vector<u8>,
): Post {
    let counter = user.post_counter();

    let post = Post {
        id: derived_object::claim(user.uid_mut(), counter),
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
        fee: post.fee,
        public_content,
        supply_cap,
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

    match (self.supply_cap) {
        // If the post's supply is capped, check if it's sold out.
        PostSupplyCap::Capped(cap) => assert!(self.sold < cap, ESoldOut),
        // Skip check if the post's supply is uncapped.
        PostSupplyCap::Uncapped => (),
    };
    self.sold = self.sold + 1;

    let service_fee_amount = self.fee * FEE_PERCENT / PERCENT_BASE;
    if (service_fee_amount > 0) {
        service.balance_mut().join(fee.balance_mut().split(service_fee_amount));
    };

    event::emit(PostSaleEvent {
        post_id: object::id(self),
        purchaser: ctx.sender(),
        total_paid: self.fee,
        service_fee: service_fee_amount,
        owner_payout: fee.value(),
        sold: self.sold,
    });

    self.balance.join(fee.into_balance());

    receipt::new(self.id(), ctx)
}

public fun share(self: Post) {
    transfer::share_object(self);
}

public fun withdraw(self: &mut Post, ctx: &mut TxContext): Coin<SUI> {
    self.balance.withdraw_all().into_coin(ctx)
}

public fun new_capped_supply_cap(cap: u64): PostSupplyCap {
    PostSupplyCap::Capped(cap)
}

public fun new_uncapped_supply_cap(): PostSupplyCap {
    PostSupplyCap::Uncapped
}

//=== Public View Functions ===

public fun id(self: &Post): ID {
    self.id.to_inner()
}

//=== Assert Functions ===

public(package) fun authorize_receipt(self: &Post, receipt: &Receipt) {
    assert!(self.id() == receipt.post_id(), 0);
}
