module redacted::receipt;

public struct Receipt has key, store {
    id: UID,
    post_id: ID,
}

public(package) fun new(post_id: ID, ctx: &mut TxContext): Receipt {
    Receipt {
        id: object::new(ctx),
        post_id,
    }
}

public fun id(self: &Receipt): ID {
    self.id.to_inner()
}

public fun post_id(self: &Receipt): ID {
    self.post_id
}
