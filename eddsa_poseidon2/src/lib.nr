// EdDSA Poseidon2 Verifier for Noir
// Complete implementation of EdDSA signature verification using Poseidon2 hash

pub use babyjubjub::{BabyJubJubPoint, BabyJubJubPointInSubgroup, BabyJubJubScalarFieldElement};
use poseidon2::bn254::permutation;
mod tests;

// Domain separator for EdDSA signatures: b"EdDSA Signature"
global DOMAIN_SEPARATOR: Field = 360302137480307891234917541314130533;

/// EdDSA Poseidon2 Verifier
///
/// Verifies an EdDSA signature using Poseidon2 hash function
///
/// # Inputs
/// - pub_key: The signer's public key (must be in the prime-order subgroup)
/// - signature_s: The scalar component of the signature (must be below the subgroup order)
/// - signature_r: The point component of the signature (must be on the curve)
/// - message: The message that was signed
///
/// # Safety
/// Apart from rejecting an identity `pub_key`, this function does not check these properties,
/// it relies on the input types. Build `pub_key`, `signature_s` and `signature_r` with their
/// `new` constructors, or check them yourself. Do not take them as struct inputs to `main` or
/// from an unconstrained function, since no check runs there and verification is then unsound.
/// See the [babyjubjub safety hazard section](https://github.com/TaceoLabs/oprf-nr/blob/v3.0.0/babyjubjub/src/lib.nr#L5-L42).
///
/// # Verification Equation (cofactored)
/// 8*(S*G - R - h*A) == Identity
/// where h = Poseidon2(domain_separator, Rx, Ry, Ax, Ay, M, 0, 0)
pub fn verify_eddsa_poseidon2(
    pub_key: BabyJubJubPointInSubgroup,
    signature_s: BabyJubJubScalarFieldElement,
    signature_r: BabyJubJubPoint,
    message: Field,
) -> bool {

    // Step 1 - Check that pub_key is not the identity element
    assert(pub_key.is_not_identity(), "Public key cannot be identity");

    // Step 2 - Compute h = Poseidon2(domain_separator, Rx, Ry, Ax, Ay, M, 0, 0)
    let hash_state = permutation::t8([
        DOMAIN_SEPARATOR,
        signature_r.x(),
        signature_r.y(),
        pub_key.x(),
        pub_key.y(),
        message,
        0,
        0,
    ]);

    let hash = hash_state[1];

    // Step 3 - Compute S*G - h*A (h is in base field Fq, so use scalar_mul_base_field)
    let h_a = pub_key.scalar_mul_base_field(hash);
    let s_g = BabyJubJubPointInSubgroup::generator_scalar_mul(signature_s);
    let v = s_g.subtract(h_a);

    // Step 4 - Cofactored check 8*(S*G - h*A) == 8*R. The factor 8 clears any torsion in R,
    // so R only needs to be on the curve, not in the subgroup.
    v.double().double().double().equals(signature_r.multiply_by_cofactor())
}
