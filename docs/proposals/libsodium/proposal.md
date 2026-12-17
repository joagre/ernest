# libsodium for Ernest

Status: a note, kept so that the thinking is not lost. Decided on 2026-12-18: `libs/crypto` is not rewritten over libsodium. What only libsodium gives comes as a package, ernest-libsodium, when a program needs it. No item of the plan holds it.

The facts below were read on 2026-12-18, on OTP 29 over OpenSSL 3.5.10.

## The question

Should `libs/crypto` be rewritten over libsodium wherever libsodium can do the work, and gain libsodium's high-level constructions? Today `Crypto` is four shims over the host's `crypto` (report Appendix G.9): `sha1`, `sha256`, `randomBytes` and `bitXor`.

## What the host has

`crypto:supports()` lists, among others:

- Ed25519 and ECDSA signatures, X25519 key agreement, and RSA;
- ChaCha20-Poly1305 and AES-GCM;
- SHA-2, SHA-3, BLAKE2b, HMAC and Poly1305;
- PBKDF2, and `crypto:mod_pow` on integers of any size;
- ML-KEM, and ML-DSA signatures, which the binding below does not have.

Each is one `foreign fn` away from Ernest.

## What only libsodium has

- **Its high-level constructions**: box and sealed box, secretbox with a nonce that may be drawn at random, secretstream, and kx. Over the host's primitives, Ernest would design each construction or rewrite libsodium's from its description, and either is a library's work.
- **Argon2id**, the password hash.
- **Ristretto255**, a group whose points can be added and multiplied by a scalar, to build ElGamal encryption and proofs over it. The host multiplies a point only inside a key agreement, and does not add points. ElGamal over a prime field is the host's, with `mod_pow` and `Int`, at keys of 3,072 bits where Ristretto255's are 32 bytes.

## Why `Crypto` stays on the host

- **libsodium has half of it.** It has SHA-256 and random bytes. It has no SHA-1, which WebSocket's opening handshake names (RFC 6455), and no exclusive or of two byte strings. Those two would stay on the host's `crypto`.
- **The toolchain calls it.** `ern unpack` checks each archive by `Crypto.sha256` (Appendix G). Over libsodium, `ern` itself would need libsodium on every machine, and Ernest asks a machine for a new OTP and nothing else new.
- **Principle 5.** A feature costs a program that does not use it nothing. A program that only takes a digest would pay for the install of libsodium.
- **Appendix G.** A library is listed there where a job of the toolchain calls it, where it stands on the runtime's own, or where it gives a module of the host its types. A library over libsodium is none of them, so it is a package (§11.9).
- **Two libraries in a node.** The host's TLS keeps OpenSSL loaded, so a node would carry two cryptographic libraries.

`Crypto` grows as `sha256` grew: a primitive the host has enters it as a typed shim when a program asks.

## ernest-libsodium

A package in a repository of its own, made from ernest-template as ernest-epx was, over the Hex package `libsodium` ([its documentation](https://libsodium.hexdocs.pm/readme.html), [its repository](https://github.com/potatosalad/erlang-libsodium)).

The binding:

- **A NIF with libsodium 1.0.22's source compiled in.** The machine needs no system libsodium. The build needs a C compiler, make, and OTP 27 or later.
- **MIT, and libsodium itself ISC.** One maintainer; the last push was on 2026-10-26.
- **What it covers**: box and sealed box, secretbox, sign, pwhash with Argon2id, kx, secretstream, generichash, the AEADs, ML-KEM-768 and X-Wing, and the Ristretto255 core. A call over 64 KiB, and every password hash, runs on a dirty scheduler.

The binding fits the template as epx does. It stands at `erl/libsodium`, a submodule that `ERL_DEPS` names. Its Makefile is erlang.mk's, so the template's `make -C erl/libsodium` builds it. The package's `NAME` is `libsodium`, the name of the binding's application, since the host finds a package's `priv/` only for the application of the package's name. `ERL_PRIV` names `libsodium_nif.so`.

## Open, for when a program asks

- **Which functions.** The ones the program asks for: the high-level constructions first, and the Ristretto255 core where the program builds on the group.
- **The types of keys.** The binding takes and answers bytes. A type each for a public key, a secret key and a nonce would make a swapped argument a compile error. Whether that is worth a type each is decided with the first function.
- **The NIF.** Guide §8.6 begins with a port program, since a crash in a NIF ends the node. The recommendation is to take the binding's NIF as ernest-epx takes epx's. A call of libsodium is short, a long one runs dirty, and a port program would be a second binding to write and keep.
