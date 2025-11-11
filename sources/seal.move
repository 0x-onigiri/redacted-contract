module redacted::seal;

use redacted::receipt::Receipt;
use sui::bcs;

const ENoAccess: u64 = 0;

entry fun seal_approve(id: vector<u8>, receipt: &Receipt) {
    let mut prepared = bcs::new(id);
    assert!(receipt.post_id().to_address() == prepared.peel_address(), ENoAccess);
    assert!(prepared.into_remainder_bytes().is_empty(), ENoAccess);
}
