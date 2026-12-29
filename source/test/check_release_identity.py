#!/usr/bin/env python3
"""Verify a built Android APK against a trusted previous release, before publication.

The expected SHA-256 is the public signing certificate fingerprint of the APK
actually distributed to players; it is NOT a file checksum or a keystore password.
"""
import argparse
import re
from pathlib import Path

PACKAGE = "com.vc351.masoeurlalune"
MAX_ANDROID_VERSION_CODE = 2_100_000_000
# Official 4.1.2 was signed with a publicly exposed test key. Never trust it as
# a release signing authority. A separately reviewed migration is required.
COMPROMISED_CERTS = {"58802bb54b645ccada669ef966c14e669c0d5fc34b38b84e2bb1bc4471af1f81"}


def normalized_cert(text: str) -> str:
    text = text.strip().replace(":", "").lower()
    if not re.fullmatch(r"[0-9a-f]{64}", text):
        raise ValueError("Set the verified previous APK's SHA-256 signing certificate fingerprint.")
    if text in COMPROMISED_CERTS:
        raise ValueError("Previous release used a public test signing key; secure signing migration is required.")
    return text


def prior_code(text: str) -> int:
    if not re.fullmatch(r"[1-9][0-9]{0,9}", text):
        raise ValueError("Set the verified previous APK's positive integer Android versionCode.")
    value = int(text)
    if value >= MAX_ANDROID_VERSION_CODE:
        raise ValueError("Previous Android versionCode is out of range.")
    return value


def verify(cert_output: str, badging_output: str, expected_cert: str,
           expected_prior_code: str, expected_version: str,
           expected_build_code: str) -> tuple[str, int]:
    pin = normalized_cert(expected_cert)
    previous = prior_code(expected_prior_code)
    current_code = prior_code(expected_build_code)
    # Refuse multiple signers or ambiguous output; a signer transition needs
    # a deliberate Android signing-lineage migration and independent verification.
    signers = re.findall(r"^Signer #\d+ certificate SHA-256 digest:\s*([0-9a-fA-F:]+)\s*$",
                         cert_output, re.MULTILINE)
    if len(signers) != 1 or normalized_cert(signers[0]) != pin:
        raise ValueError("APK signing certificate differs from the installed release.")
    package_rows = re.findall(r"^package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'",
                              badging_output, re.MULTILINE)
    if len(package_rows) != 1:
        raise ValueError("Expected exactly one Android package identity.")
    package, code_text, version = package_rows[0]
    code = prior_code(code_text)
    if package != PACKAGE or version != expected_version:
        raise ValueError("APK package name or versionName does not match this game and BUILD.")
    if code != current_code or code <= previous:
        raise ValueError("APK versionCode must equal this build and exceed the trusted installed version.")
    abi_rows = re.findall(r"^native-code:\s*(.*)$", badging_output, re.MULTILINE)
    if len(abi_rows) != 1 or "'arm64-v8a'" not in abi_rows[0]:
        raise ValueError("APK is missing the required ARM64 Android runtime.")
    return pin, code


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--expected-cert", required=True)
    parser.add_argument("--previous-code", required=True)
    parser.add_argument("--build-code", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--cert-output", type=Path)
    parser.add_argument("--badging-output", type=Path)
    args = parser.parse_args()
    try:
        normalized_cert(args.expected_cert)
        baseline = prior_code(args.previous_code)
        if prior_code(args.build_code) <= baseline:
            raise ValueError("Workflow versionCode is not newer than the trusted installed baseline.")
        if bool(args.cert_output) != bool(args.badging_output):
            raise ValueError("Provide both APK verification outputs or neither for preflight.")
        if args.cert_output:
            pin, code = verify(args.cert_output.read_text(), args.badging_output.read_text(),
                               args.expected_cert, args.previous_code, args.version, args.build_code)
            print(f"Verified original signing certificate: {pin}; new versionCode: {code}")
        else:
            print("Trusted APK identity prerequisites present; actual APK verification still required.")
    except ValueError as exc:
        parser.exit(1, f"Release blocked: {exc}\n")


if __name__ == "__main__":
    main()
