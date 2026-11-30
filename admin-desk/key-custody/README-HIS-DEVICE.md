# security@anexomail.com: making the key on YOUR device (one step at a time)
The private key is made, kept and used ONLY on your own computer. It is never uploaded. The script makes no network call. Only `public.bin` goes to the server.
## Step 1: get sq with the OpenSSL backend (once)
sq must be Sequoia 1.5 or newer, built with the OpenSSL backend, and that OpenSSL must be 3.5 or newer (older OpenSSL cannot make ML-DSA keys).
- Linux (Debian 13 or Ubuntu 25.10 or newer, they ship OpenSSL 3.5): `sudo apt install cargo pkg-config libssl-dev capnproto clang` then `cargo install sequoia-sq --locked --no-default-features --features crypto-openssl`
- macOS: `brew install rust openssl@3 capnp pkg-config` then `OPENSSL_DIR=$(brew --prefix openssl@3) cargo install sequoia-sq --locked --no-default-features --features crypto-openssl`
- Windows: use WSL with Ubuntu 25.10 or newer, then the Linux line.
Check: `sq version` must say `cryptographic backend OpenSSL 3.5` or higher. The script checks this itself and stops if not.
Honest limit: these install lines are written from the Sequoia and OpenSSL documentation and from my own sandbox build; they have not been run on your computer yet. If one fails, paste the last 10 lines to Claude.
## Step 2: run the script
`bash key-make.sh`   (it asks the passphrase twice; use 5 or more random words, 20 characters at least)
It makes the key in `~/anexo-security-key` (mode 700), refuses a cloud-synced folder, writes `revocation.pgp`, extracts `public.bin`, proves public.bin has NO secret packet, tests encrypt/decrypt and prints the fingerprint and the one server line.
## Step 3: keep it safe
`secret.pgp` + passphrase: one encrypted copy on an encrypted offline medium, one sealed copy elsewhere. `revocation.pgp` apart from `secret.pgp`. Never email, chat, cloud or upload `secret.pgp`.
## Step 4: only the public file goes to the server (G3c)
Send Claude the fingerprint and the sha256 the script printed. Copy `public.bin` to the server and run the one `key-add` line the script printed. The database refuses any secret key or armored text anyway (AD48).
