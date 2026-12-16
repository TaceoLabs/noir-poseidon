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
/// - signature_s: The scalar component of the signature
/// - signature_r: The point component of the signature (must be on the curve)
/// - message: The message that was signed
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

    // Step 4 - Check 8*(S*G - h*A) == 8*R, which is the cofactored equation
    // 8*(S*G - R - h*A) == Identity. R only needs to be on the curve, which its type
    // guarantees. Any curve point decomposes uniquely as R = R' + T, where R' is in the
    // prime-order subgroup and T is torsion (order dividing the cofactor 8). Multiplying by 8
    // removes T, so the outcome is the same whether or not R is in the subgroup.
    v.double().double().double().equals(signature_r.multiply_by_cofactor())
}
