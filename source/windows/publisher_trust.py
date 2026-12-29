"""Publication gate: embed the owner-approved Ed25519 public key at build time.

Preview builds must keep this empty. Never copy a private signing key here.
"""
PINNED_PUBLISHER_PUBLIC_KEY_PEM = b""

# Owner-approved independent Windows update publisher SPKI DER fingerprint.
EXPECTED_SPKI_SHA256 = "4ed6525661aa2b8f037c9eca4f3c8afacb27705c617f61de902e9c23097c6312"
PREVIEW_BUILD = True

# Build-time feature gate. Never enabled in previews or unreviewed releases.
RESOURCE_DELTA_ENABLED = False
