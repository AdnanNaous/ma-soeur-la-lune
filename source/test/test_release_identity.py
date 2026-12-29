import unittest
from check_release_identity import verify, COMPROMISED_CERTS, normalized_cert

CERT = "ab" * 32
SIG = f"Signer #1 certificate SHA-256 digest: {CERT}\n"
BADGE = (
    "package: name='com.vc351.masoeurlalune' versionCode='203' versionName='4.1.3'\n"
    "sdkVersion:'29'\n"
    "native-code: 'arm64-v8a'\n"
)


class ReleaseIdentityTest(unittest.TestCase):
    def call(self, sig=SIG, badge=BADGE, pin=CERT, previous="202", build="203", name="4.1.3"):
        return verify(sig, badge, pin, previous, name, build)

    def test_valid(self):
        self.assertEqual(self.call(), (CERT, 203))

    def test_colon_pin(self):
        self.assertEqual(self.call(pin=":".join(["AB"] * 32)), (CERT, 203))

    def test_compromised_public_signer_is_rejected(self):
        for cert in COMPROMISED_CERTS:
            with self.assertRaisesRegex(ValueError, "secure signing migration"):
                normalized_cert(cert)
            with self.assertRaises(ValueError):
                self.call(sig=SIG.replace(CERT, cert), pin=cert)

    def test_identity_failures(self):
        cases = [
            {"pin": ""}, {"pin": "zz" * 32}, {"pin": "cd" * 32}, {"sig": ""},
            {"sig": SIG + SIG.replace("#1", "#2")}, {"badge": ""},
            {"badge": BADGE.replace("com.vc351.masoeurlalune", "other.app")},
            {"badge": BADGE.replace("4.1.3", "4.1.2")}, {"previous": "203"},
            {"previous": "204"}, {"previous": "0"}, {"build": "204"},
            {"badge": BADGE.replace("'arm64-v8a'", "'x86_64'")},
            {"badge": BADGE + BADGE}, {"previous": "NaN"}, {"build": "2100000001"},
        ]
        for args in cases:
            with self.subTest(**args), self.assertRaises(ValueError):
                self.call(**args)


if __name__ == "__main__":
    unittest.main()
