# Centrum e-mail on the N900

The password is never written into the repository. Use an **application password** (in the account settings of Centrum) if it offers one.

## Servers (verified from the phone with curl, 2026-11-05)
| Service | Server | Port | Security | Login |
|---|---|---|---|---|
| Incoming (IMAP) | `imap.centrum.cz` | 993 | SSL/TLS (implicit), TLS 1.3 | the whole address `name@centrum.cz`, AUTH PLAIN |
| Outgoing (SMTP) | `smtp.centrum.cz` | 465 | SSL/TLS (implicit), TLS 1.3 | the same, AUTH PLAIN / LOGIN |

Verified: IMAP login and listing of folders, SMTP login and sending of a test e-mail (the server answered `250 Ok: queued`).
Not verified: STARTTLS on port 587 (not tried), POP3.
The folders on the server have Czech names in the IMAP encoding (`Hromadn&AOE-` = bulk, `odeslan&AOE-` = sent, `ko&AWE-` = trash).

## From the command line (curl 8.23 of the package `curl`)
Do not put the password on the command line (it shows in `ps`); pass the configuration through stdin:
```sh
printf 'user = "name@centrum.cz:PASSWORD"\nurl = "imaps://imap.centrum.cz/INBOX"\nrequest = "STATUS INBOX (MESSAGES UNSEEN)"\n' | ssh n900 'curl -sS -K -'
```
Sending: `url = "smtps://smtp.centrum.cz:465"`, `mail-from`, `mail-rcpt`, `upload-file = file.txt`
(a file with the headers From, To, Subject, Date and an empty line before the text).
The clock must be right before using `curl`, otherwise the certificate check fails (`ntp-sync`).

## Mutt (terminal client, packages `mutt` and `msmtp`)
Details in [apps/mutt/mutt.md](../apps/mutt/mutt.md). In short: Mutt reads over IMAP (`imaps://imap.centrum.cz/`) and sends through `msmtp`
(`smtp.centrum.cz:465`). Examples of the configuration without a password are in the packages; both Mutt and msmtp read the password from the file `~/.msmtp-password` (mode 600), so Mutt does not ask at every start. The directory `~/.mutt` must belong to the user `user`, otherwise Mutt reports `Error opening mailbox`. Verified by sending a message from Mutt (TLS 1.3, `250 Ok: queued`).

## Modest (the system client, package `modest` 3.4.8)
Modest is part of Maemo 5 (Applications → E-mail). Account settings:
1. Open E-mail and choose to add an account (wizard). There is no preset for Centrum in the database of providers; choose manual setup / another account type.
2. Account type: IMAP. Incoming server `imap.centrum.cz`, security SSL (port 993), user name the whole address.
3. Outgoing server `smtp.centrum.cz`, security SSL (port 465), authentication yes, the same credentials.

**Tried by the user (2026-11-05): Modest reports a wrong port or settings, the login does not work.** Cause: Centrum refuses TLS 1.0 (from the phone `openssl s_client` gets `tlsv1 alert protocol version` on ports 993 and 465); neither the settings nor the port are wrong. Port 143 does not offer STARTTLS. Solutions: [mutt-hildon](../apps/mutt-hildon/mutt-hildon.md), or the package `camel-lite-ssl3` ([apps/camel-lite/camel-lite.md](../apps/camel-lite/camel-lite.md)): camel-lite (the library of Modest) built with OpenSSL 3. After installing the package close Modest and open it again; the connection to imap/smtp.centrum.cz through the new library is verified, the login in Modest itself not yet.

**Verified by the user (2026-11-05): with `camel-lite-ssl3` Modest works and loads the mail from Centrum.** Mind the user name: it must be the whole address (`name@centrum.cz`) for both IMAP and SMTP. With only a part of the name Modest reported a wrong password or settings and no messages were loaded. It can be fixed in gconf (`/apps/modest/server_accounts/CentrumID_store/username` and `CentrumID_transport/username`).

The original assumption: the menu names of the wizard are from memory and may differ. Modest uses the old
NSS library (TLS up to 1.0 only, see DOC/roadmap.md, section 3) and the server refuses TLS 1.0, so it was likely to
fail with a connection or certificate error.
