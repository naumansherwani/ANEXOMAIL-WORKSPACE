# B12 STEP G3b: THE KEY ONLY HE HOLDS (his word 30 Nov 2026 19:29 PKT: "duniya ka advance, sirf mere Anexomail ke pass, duniya mein kisi ke pass nahi")
Address: security@anexomail.com. PRIVATE KEY = only on the founder's own device, never in the Command Center OS, never on a server (the AD48 guard refuses any secret packet at the database, proven on his server).
## Web research (30 Nov 2026)
1. Sequoia PQC post (sequoia-pgp.org, Nov 2025): `sq key generate --cipher-suite mldsa65-ed25519 --profile rfc9580`, ML-DSA-65+Ed25519 for certify/sign/authenticate, ML-KEM-768+X25519 for encryption; ONLY the OpenSSL backend supports post-quantum algorithms; the example secret key is "Unencrypted" unless a password is set; certificate about 42.8 KB. Confirmed by my own sandbox run (sq 1.5.1 on OpenSSL 3.6.3, tests/wkd-sq-sim.sh).
2. RFC 9980 (June 2026) = the standard these suites come from (ML-DSA-65+Ed25519 mandatory, ML-KEM-768+X25519 mandatory, higher suites ML-DSA-87+Ed448 / ML-KEM-1024+X448 recommended).
3. Hardware tokens: the search found a public issue titled "Move the licence master keys to RFC 9980 ID 30 once the YubiKey supports ML-DSA" (FerroHEALTH/FerroLICENCE #12, page could not be read, rate limited); no OpenPGP smart card with ML-DSA / ML-KEM was found. HONEST LIMIT: today the post-quantum private key cannot live inside a YubiKey or Nitrokey; it lives in a passphrase-protected secret key file.
4. Therefore the most protective design available TODAY, and what makes it "only mine":
   a) generate the key LOCALLY on his own device with key-custody/key-make.sh and an sq built with the OpenSSL backend (OpenSSL 3.5 or newer). His correction 30 Nov 19:35: the network does NOT have to be switched off; the protection is that the secret is never transmitted: the script makes no network call, refuses a cloud-synced folder, keeps the folder at mode 700 and the passphrase only in a temporary file that is deleted;
   b) protect the secret key with a long unique passphrase (RFC 9580 Argon2 S2K);
   c) write the revocation certificate at the same moment and keep it apart from the key;
   d) keep the encrypted secret on an encrypted offline medium, with ONE sealed second copy elsewhere (a lost key means the mail to security@ can never be read again);
   e) only the PUBLIC certificate (`sq key delete`) leaves the device, and it goes in by `anexomail-desk key-add`; the database refuses anything else;
   f) when OpenPGP cards get ML-DSA / ML-KEM, MOVE the key into the token (rotate = AD45 rotate event, the log keeps the history).
5. Honest truth for him: the PRIVATE key will be held by nobody else in the world. The PUBLIC certificate must be public (that is how a stranger can encrypt to security@); that is the Web Key Directory by design.
## Steps (one at a time, after his device answer)
G3b-1 his device + sq with OpenSSL 3.5+ ready; G3b-2 key made offline with a passphrase; G3b-3 revocation cert and backups; G3b-4 public cert extracted; G3c key-add (the server command); G3d my check (WKD + sq search + a test mail encrypted to it).
