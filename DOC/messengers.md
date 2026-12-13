# Instant messaging on the N900: Signal, WhatsApp, Messenger (research)

State: research of 2026-11-05. What is marked **[verified]** was found on the phone or in search results. **[estimate]** is my judgement, not tried yet.

## 1. What the N900 already has [verified on the phone]
- Telepathy: `telepathy-gabble` (Jabber/XMPP), `telepathy-haze` 0.3.2, `telepathy-ring` (GSM), `telepathy-sofiasip` (SIP), `telepathy-spirit` (Skype).
- `libpurple0`, `pidgin` 2.7.7 and `purple-extra-protocols` (packages of the community member "nix"). Haze turns libpurple plugins into accounts
  of the system IM (`account-plugin-haze`). This is the original "extensibility through modules".
- `rtcom-messaging-ui` (conversations in the native GUI) and `rtcom-accounts-ui` (account management).
- So: a new protocol = a new libpurple plugin (a `.so` file in `/opt/maemo/usr/lib/purple-2/`) and an account in the settings.
  The plugin has to be built for armel and glibc 2.5 against libpurple 2.7.7 (the purple2 API), though.

## 2. The main obstacle: TLS
All three networks use modern TLS. libpurple on the phone uses NSS or OpenSSL 0.9.8 through its ssl plugin, so at most TLS 1.0 **[estimate, check with `ssl-nss`/`ssl-gnutls` in libpurple]**. The servers refuse TLS 1.0. So a plugin built into Pidgin will not run without a new TLS layer, even if it compiles. The same problem as with Modest (roadmap.md).
Options: (a) the plugin handles TLS itself and links OpenSSL 3 statically (the built library is in `build/deps/openssl-3.5.9`),
(b) a client written in Go or another language with its own TLS, (c) our own ssl plugin for libpurple with OpenSSL 3.

## 3. By service

### Signal
- There is no official mobile client outside Android and iOS. Third-party clients are attached as a "linked device" (QR code).
- **gurk-rs**: a terminal client in Rust over the library **presage** (search results). It works and is maintained, but
  Rust and libsignal (Rust) have to be built specially for ARMv7 with kernel 2.6.28 (a problem like with Go: the new std
  needs a newer kernel; bootstrap and cross compilation are needed, **[estimate]** doable but laborious).
- **libpurple-signald**: a plugin over the daemon `signald` (Java, impossible on the N900) **[search results]**.
- **signal-cli**: Java, out of the question.
- Recommendation: try **gurk-rs** (or a `presage` demo) after trying Rust on the phone the same way as Go.

### WhatsApp
- An unofficial protocol, with the risk of the number being blocked (WhatsApp forbids it in its terms).
- **purple-gowhatsapp** (a libpurple plugin over the web interface, listed among plugins **[search results]**), written in Go
  with a library that may no longer match today's protocol **[estimate, check the state of the project]**.
- **whatsmeow** (a Go library, the base of modern bridges and clients) **[my knowledge, not confirmed by a search]**.
  Go already works on the N900 (apps/go), so our own terminal client over whatsmeow is a realistic direction.
- Relying on one unofficial way is fragile. A bridge on a server (mautrix-whatsapp) is more reliable, but it has been rejected for now.

### Facebook Messenger
- The old XMPP chat of Facebook was switched off. Today's way is **purple-facebook** (dequis; it uses the MQTT protocol of Messenger,
  has a backport for purple2, last changes in the repository in 2024 **[results]**). Facebook may flag the account as suspicious.
- The 2010 guide for the N900 with `libfacebookarm-1.64.so` is outdated and does not work **[results, an old post]**.
- Alternative: a bridge (mautrix-meta). A server again.

### Telegram (mentioned for completeness)
- `telegram-purple` is a plugin for libpurple 2 **[results]**; it depends on its own TLS/cryptography (libgcrypt/OpenSSL) and needs a new build here.
- Telegram has an open protocol, so a client in Go is possible too.

### Matrix and XMPP
- XMPP already works through Gabble (only with the TLS problem on modern servers, **[estimate]**).
- Matrix (`purple-matrix`) and the mautrix bridges cover Signal, WhatsApp and Messenger from one account. That comes with a server, which
  is excluded for now. It is worth deciding, because only one simple client stays on the phone.

## 4. Ways, from the cheapest
1. **Pidgin + libpurple on the phone** (already installed) and only write the plugin. Building a plugin for purple2 and fixing TLS. One can start with
   `purple-facebook` and `purple-gowhatsapp`, because they are written for purple2.
2. **A terminal client in Go** (our own or over whatsmeow). Modern TLS and minimal dependencies.
3. **Rust (gurk-rs/presage) for Signal**, once it is verified that Rust runs on kernel 2.6.28.
4. **BitlBee** (an IRC gateway, libpurple): run a local gateway on the phone and connect any IRC client (irssi, weechat).
   This is the terminal way wanted in the first wave. **[estimate]**
5. Later: a native Hildon application, or integration into rtcom-messaging through Telepathy.

## 5. First steps
1. Check the TLS layer of libpurple on the phone (which ssl plugin there is, which TLS versions it knows).
2. Try `finch` or Pidgin with an XMPP account against a modern server, to know whether TLS 1.2 works.
3. Build purple-facebook (the purple2 backport) and try to log in with a test account.
4. Rust: a hello world for armv7 and run it on the phone (like the Go test).
5. Decide about a bridge (mautrix + Matrix) according to what comes out of steps 1–4.

## Sources
- [List of Pidgin plugins (petermolnar)](https://code.petermolnar.net/petermolnar/awesome-pidgin-plugins)
- [purple-facebook (dequis)](https://github.com/dequis/purple-facebook)
- [telegram-purple (majn)](https://github.com/majn/telegram-purple)
- [gurk-rs](https://github.com/boxdot/gurk-rs) and [presage](https://github.com/whisperfish/presage/)
- [Post on talk.maemo.org about the Facebook plugin (2010)](https://talk.maemo.org/archive/index.php/t-39331.html)
