module redacted::user;

// === Imports ===

use std::string::{String};
use sui::{
    derived_object,
};
use redacted::service::{Service};

// === Structs ===

public struct User has key {
    id: UID,
    name: String,
    post_counter: u64,
}

// === Public Functions ===

public fun create(service: &mut Service, name: String, ctx: &TxContext): User {
    User {
        id: derived_object::claim(service.uid_mut(), ctx.sender()),
        name,
        post_counter: 0,
    }
}

// TODO: createと一緒にする
public fun transfer(self: User, recipient: address) {
    transfer::transfer(self, recipient);
}

public fun update_name(self: &mut User, name: String) {
    self.name = name;
}

// === View Functions ===

public fun post_counter(self: &User): u64 {
    self.post_counter
}

// === Package Functions ===

public(package) fun uid_mut(self: &mut User): &mut UID {
    &mut self.id
}

public(package) fun increment_post_counter(self: &mut User) {
    self.post_counter = self.post_counter + 1;
}
