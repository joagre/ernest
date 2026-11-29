# ernest-lang.org's deployment in Ernest's repository

Status: ready, decided with the user on 2026-11-29 (the log's *The Site's Deployment, Ready*), and built next. Nothing is built yet, and nothing on the web machine changes when it is. The plan's MVP 4.5, item 184, and the log's *The Site's Deployment Comes to Ernest*, which decided the move and who makes it.

## What it proposes

ernest-httpd's `deploy/` and the paragraphs of its design's section 13, *The deployment*, that describe ernest-lang.org's machine move to this repository, as `site/deploy/` and a section of [`docs/design/site.md`](../../design/site.md). The server keeps its code, its client, its smoke test, its archive and its installation, and names no machine. One commit in each repository makes the split. No deploy is part of it: the machine runs on as it does, and the first deploy after it is the first one made from this repository.

## Where the line falls

The server serves a root, hosts and listeners from a configuration, and connects a WebSocket to a program the configuration names. Which machine, which user, which unit, which certificate, which container and which caps are the site's.

**The files.** Each moves under its own name.

| ernest-httpd's `deploy/` | Here | What it is |
|---|---|---|
| `README.md` | `site/deploy/README.md` | the operator's steps, from a bare machine to the smoke test |
| `config.json` | `site/deploy/config.json` | the server's configuration, with its `shell` member in it |
| `ernest-httpd.service` | `site/deploy/ernest-httpd.service` | the unit |
| `certbot-deploy.sh` | `site/deploy/certbot-deploy.sh` | the certificate's hook |
| `logrotate` | `site/deploy/logrotate` | the access log's rotation |
| `Containerfile`, `shell-start.sh` | the same names | the demo shell's image and its start |
| `shell.sh` | `site/deploy/shell.sh` | the wrapper that ends a container with its terminal |
| `ernest-shell.slice` | `site/deploy/ernest-shell.slice` | the processor's cap over every container |

They stand under `site/`, the website's own files, and not in a `deploy/` at the repository's top: there a reader would take it for how an Ernest program is deployed, which `guide/deployment.md` owns (principle 1). The generator reads `site/templates/`, `site/root/` and three named files, so nothing under `site/deploy/` reaches a page. The release archive is the tree `make install` stages and carries none of `site/`.

**The configuration is one file.** Today the shipped `config.json` holds no `shell`, and step 7 of the steps has the operator write the member into it by hand. The site has a shell, so here the file holds the member, and is the file the machine's `node/config.json` is: read today, the two agree in every member, the machine's holding the `shell` member that step 7 prints.

**The design.** Of that section these paragraphs move, as they stand but for their paths and for their citations of the design's other sections, which become citations of the server's design: its opening sentence, *The directory*, *The unit* with the unit's stop, its capabilities and its end, *The certificate*, *The log*, *The shell's image*, *The shell's nodes*, *The shell's wrapper*, *The shell's slice*, *The shell's command*, *The configuration* and *The shell's member*. They become `docs/design/site.md`'s section *The deployment*.

These stay the server's: the launcher, `make` given an `ERN`, *The archive*, *The installation*, *The smoke test* and *The checks*.

`docs/design/site.md` gives six things to the server or its design's *The deployment*: the policy that allows no inline script, the container a visitor gets and its image, the container's numbers, the copy of `build/site/` to the host, the shell page's sentences that are true of ernest-lang.org's server, and the site running on ernest-httpd. Each sentence then names the note's own section, so the policy and the pages it constrains have one owner.

**The plan.** The server's plan holds the reading of the shell's cap around 2027-01-28. It becomes an item of this plan with its date.

## What the split writes in ernest-httpd

One commit, by paths, while no session works there and its tree is clean, pushed on the user's word. It moves and removes, and changes one line beyond a path, named below. The line and the rename were decided with the user on 2026-11-29 (the log's *The Split's One Line in the Server*).

- `deploy/` goes, but for `config.json`.
- `deploy/config.json` is renamed `test/fixtures/config.json`, its text unchanged. Two of `Smoke`'s tests read it as a configuration with a `tls` listener, a redirect listener and three redirect hosts, `takes the ports of the configuration` and `refuses a command line it cannot take`, and their paths follow. It is a test's input from then on, as the host names in the server's tests are, and the site's configuration is this repository's alone.
- `Smoke`'s test `holds the files of deploy/` goes, with the functions only it calls. It held the files that left.
- The design's section 13 loses the paragraphs above, keeps its number and its heading, and gains one sentence that names ernest-lang.org's deployment in this repository as one worked deployment.
- `README.md` and `docs/README.md` lose their lines on `deploy/`, and the README's sentence on the server's machine becomes that same pointer.
- The plan's milestone 3 says the split is made and what it left; the log gains its entry, citing this log's.
- Each line of `docs/known_issues.md` is read for whose it is. Two name the wrapper, a container whose wrapper is killed first and the directory a killed wrapper leaves, and one that is the wrapper's alone comes here with it.

**The one line beyond a path.** The Makefile's `smoke` runs `Smoke` on `deploy/config.json`. A release archive that carries no such file would ship a target that cannot run, so the target takes `CONFIG=`, required beside `HOST=`, as `make run` takes `CONFIG=` already. `Smoke.main` takes the path as its second argument today, so no code of the program changes.

**What it leaves to the server's own session**, written into that plan as the first steps of its next release, the generic one:

- what its README says to a stranger who runs it under a service manager. The moved paragraphs held facts of the server among the site's: that it ends with status 143, that a reload reads the node's peers and nothing of the configuration, what a unit's stop must wait for, that ports under 1024 need a capability, that `podman run` leaves a container running whose terminal hangs up, and that the access log is rotated by rename. The server's session writes them for anyone. This session, deploying from the archive by that README, files what it leaves unsaid on the server's tracker, as a stranger does;
- whether `test/fixtures/config.json` stays a fixture or becomes an example of a configuration with TLS;
- the release.

## What is built here

- `site/deploy/`, the files above, from the server's last commit, and `sudoers`, new, which *Who runs what on the machine* gives. The steps gain its installation, the user's to run once. Its `Containerfile` is newer than the image the machine runs, since it writes each `ernest.conf` whole, so the image is built again at the first deploy.
- `site/deploy/README.md`, the steps rewritten for where the files come from: the deployment's files from a checkout of this repository, the site from `make site TAG=`, Ernest and the server each from its release archive. The step that writes the `shell` member goes. Four short sections say which steps run again and as which user: *A new site*, *A new Ernest*, *A new server* and *A changed configuration*.
- `docs/design/site.md`'s *The deployment*, and its six sentences re-pointed.
- `docs/clean_room.md`'s sentence: a part one repository hands to another is moved whole by the receiving session.
- `docs/reviews/release.md`'s step: once ernest-httpd has released on the new release, the site is built from the tag and deployed with the new Ernest, the server and the image, so that the shell a visitor starts is the release the pages describe. It went so at 0.12.0, as a plan item.
- `docs/development.md`'s layout, `site/README.md` and `docs/README.md`, a line each.
- `site/projects.md`'s line on ernest-httpd: "A web server: static files over TLS, and a terminal in the browser connected to a program on the server. ernest-lang.org runs on it." It goes live with the next release's site.
- The plan: item 184 closes; items 180, 4 and 179 name the site's deployment where they name the server's; the shell's cap read gets its item.

**A test.** `make test-site` gains one test of what two files of this repository must agree on, which no step of a deploy would catch before a visitor did:

- the configuration's canonical host, its shell's origin and its policy's `wss://` host are the origin the generator writes into the sitemap;
- the configuration's `shell.client` is the path the site's script imports the client from;
- the unit's `TimeoutStopSec` is above the configuration's `timeouts.write`, `timeouts.file` and `shell.hangup` and the 85 seconds of report §8.7 together;
- the OTP release the `Containerfile` names is the one the steps fetch and build.

The server's test compared each file with its design line by line. That is not built here: the design note describes and is not authoritative, and each file is its own owner.

**What holds the rest** is the deploy itself: the server refuses a configuration at its start and says the field, and the smoke test runs the six checks from outside.

## Who runs what on the machine

Decided with the user on 2026-11-29 (the log's *Ernest's Session Operates the Web Machine*).

The steps divide by user. The server's user, `httpd`, installs Ernest and the server under its prefix, builds the image, writes the configuration, copies the site and runs the smoke test. The superuser installs the unit, the certificate's hook and the rotation, builds OTP, stops and starts the unit and reads its journal. `httpd` is in no group that may use `sudo`.

- **This session operates the machine as `httpd`**, over `ssh` from the development machine.
- **A deploy waits for the user's word**, as a push does. A read needs none: the unit's state, its journal, a file's digest, the site fetched from outside.
- **A rule of `sudo` gives `httpd` the unit and its journal**, and nothing else. `site/deploy/sudoers`, installed by the superuser as `/etc/sudoers.d/ernest-httpd`, mode 0440, and checked by `visudo -c`:

  ```
  httpd ALL=(root) NOPASSWD: /usr/bin/systemctl stop ernest-httpd.service, \
      /usr/bin/systemctl start ernest-httpd.service, \
      /usr/bin/systemctl restart ernest-httpd.service, \
      /usr/bin/journalctl -u ernest-httpd.service --no-pager, \
      /usr/bin/journalctl -u ernest-httpd.service --no-pager -n 100
  ```

  Each command is written whole, with its arguments, so `sudo` takes no other. `journalctl` runs with no pager, since a pager run as the superuser gives a shell. So a deploy is one run: staged as `httpd`, the unit stopped and started, the smoke test, and the way back where a check fails.
- **`httpd` is not made a member of the group `sudo`.** The account runs the public server and every visitor's container, so whoever broke out of either would be the superuser. The rule above grants that account nothing it lacks: it may kill its own server today, and reads what the server wrote.
- **What writes under `/etc` or `/usr/local` stays the user's hands**: the unit, the hook, the rotation, this rule and OTP. A rule for any of them would let `httpd` install a file of its own choosing as the superuser. They change seldom; the session gives the exact lines and waits.

A new site alone needs no restart and no `sudo`: the server serves a file at the next request.

## What the first deploy meets

**The site's largest file is 10 KB under its cap.** The configuration's 80 connections a listener are sized so that two listeners' connections, each holding five times the site's largest file, stay within 256 MiB, which bounds that file at 335,544 bytes. `report/language.html` is 325,177 bytes at 0.12.0, and the report has grown since, so the round of MVP 4.5 is likely to pass the bound. *A new site* checks the largest file against the configuration before the copy and stops where it is over. To decide with the user then: fewer connections a listener, or a bound above 256 MiB, which was set when the machine had 1.9 GB and it has 8.

**Whether the smoke test runs from an installation.** The installation holds `Smoke`'s compiled module. Whether `ern run` on it finds the modules beside it, with no `make` and no unpacked archive, is tried at the first deploy. Where it does not, the archive's `make smoke CONFIG=` runs it, and the gap is the first issue filed.

## What this does not propose

- No deploy, and no change on the machine.
- No script in place of the steps. They were walked once at the switch; a script is weighed when they have been walked from this repository.
- No change to how the server is built, run or released, and no code of it but the `smoke` target's one line.
- No third repository for the deployment, set aside when the move was decided.
