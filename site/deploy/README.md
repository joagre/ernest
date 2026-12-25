# ernest-lang.org's deployment

The operator's steps, in their order, from a machine with Debian 13, systemd, podman and certbot to the smoke test passing: the site ernest-lang.org served by ernest-httpd. Each step gives its commands and what it says when it fails. What each file of this directory is, and the site's arrangement on the machine, is [`docs/design/site.md`](../../docs/design/site.md)'s *The deployment*; the files stand here as they are installed.

A line whose prompt is `dev$` is typed in a shell on the development machine, in a checkout of Ernest's repository. A line whose prompt is `httpd$` is typed in a shell of the server's user, `ssh httpd@ernest-lang.org`, in its home, with `export PATH=/home/httpd/opt/local/bin:$PATH`. The `bin` of the user's prefix then comes first, so that the prefix's `ern` is found once step 4 installs it, and `/usr/local`'s `erl` after it. A line whose prompt is `$` is typed by the operator on the machine, `sudo` before what the superuser runs.

The `dev$` and `httpd$` lines are what Ernest's session runs, each deploy on the user's word. The `$` lines are the user's: what writes under `/etc` or `/usr/local` is the superuser's, and stays in the user's hands. The rest of who runs what is *The deployment*'s.

## 1. The machine

The machine runs Debian 13 with systemd, podman and certbot, `sudo apt install podman certbot curl rsync`, its ports 80 and 443 open, and the four names in DNS: `ernest-lang.org`, `www.ernest-lang.org`, `ernest-lang.se` and `www.ernest-lang.se`.

Each of the two ports has a listener on `0.0.0.0` and one on `::`, since a listener takes connections of its address's family alone. The four names resolve to the machine's address of each family it serves.

The deployment's files come from a checkout of Ernest's repository, this directory, and the site from `make site TAG=` there (step 5). Ernest and the server each come from its release archive on GitHub, which `httpd` fetches by `curl` on the machine beside its checksum and checks by `sha256sum -c` (step 4). In the commands and lines below:

- `RELEASE` stands for the server's version.
- `VERSION` stands for Ernest's, the one the server's release was built with, which its section of `CHANGES.md` names.
- `TAG` stands for the tag of Ernest's that the site is written from.

## 2. The user

The server runs as its own user, `httpd`, whose home, `/home/httpd`, holds everything of the server's: the prefix it is installed under, `opt/local`, its directory, `ernest-httpd`, and podman's storage. The user has a home, the login shell `/bin/bash`, since Ernest's session logs in as it, and the subordinate user and group numbers rootless podman maps the container's users to:

```console
$ sudo useradd --create-home --home-dir /home/httpd --shell /bin/bash httpd
$ grep httpd /etc/subuid /etc/subgid
```

`grep` prints a line of each file. Where it prints none, `useradd` gave the user no range: give one of 65536 that no other line of the files holds, `sudo usermod --add-subuids 300000-365535 --add-subgids 300000-365535 httpd`. Without a range podman later says `potentially insufficient UIDs or GIDs available in user namespace`.

A user made before is refused, `useradd: user 'httpd' already exists`. If that user has no login shell, give it one, `sudo usermod --shell /bin/bash httpd`.

The development machine's public key is `httpd`'s `~/.ssh/authorized_keys`, owned by `httpd`, mode 0600, its directory 0700, which the operator installs from a copy in the operator's home:

```console
dev$ scp ~/.ssh/id_ed25519.pub ernest-lang.org:httpd.pub
$ sudo install -d -o httpd -g httpd -m 0700 /home/httpd/.ssh
$ sudo install -o httpd -g httpd -m 0600 httpd.pub /home/httpd/.ssh/authorized_keys
dev$ ssh httpd@ernest-lang.org true
```

The last command prints nothing. A key that is not the one the development machine offers, or a `.ssh` that others may write, is refused, `Permission denied (publickey)`.

Copy the deployment's files from the checkout to the machine twice:

- Into `httpd`'s home as `deploy/`, for what `httpd` installs: the configuration, the image's two files, the wrapper and the slice.
- Into the operator's home as `~/deploy/`, for what the superuser installs: the unit, the hook, the rotation and the rule of `sudo`.

The superuser installs only from the operator's copy, so that no file `httpd` can write is installed as the superuser:

```console
dev$ scp -r site/deploy httpd@ernest-lang.org:
dev$ scp -r site/deploy ernest-lang.org:
```

## 3. Erlang/OTP

Build OTP from its source release, the one the shell's image runs, since `ern` runs on Erlang/OTP 29, which Debian 13 does not package. The superuser installs it under `/usr/local`, where the server's user and the operator both find it:

```console
$ sudo apt install build-essential autoconf libncurses-dev libssl-dev
$ curl -fLO https://github.com/erlang/otp/releases/download/OTP-29.1.2/otp_src_29.1.2.tar.gz
$ tar -xzf otp_src_29.1.2.tar.gz && cd otp_src_29.1.2
$ ./configure --prefix=/usr/local && make && sudo make install
$ erl -noshell -eval 'io:format("~s~n", [erlang:system_info(otp_release)]), halt().'
29
```

`./configure` ends with the applications it will not build. Where `crypto` and `ssl` are among them, install `libssl-dev` and configure again: it found no OpenSSL, which the server's TLS needs. An `erl` that prints another release is another one earlier on `PATH`, a package's; `which erl` says which.

## 4. Ernest and the server

Each archive is fetched with its checksum and checked before it is unpacked:

```console
httpd$ curl -fLO https://github.com/ernest-language/ernest/releases/download/vVERSION/ern-VERSION.tar.gz
httpd$ curl -fLO https://github.com/ernest-language/ernest/releases/download/vVERSION/ern-VERSION.tar.gz.sha256
httpd$ sha256sum -c ern-VERSION.tar.gz.sha256
ern-VERSION.tar.gz: OK
httpd$ curl -fLO https://github.com/joagre/ernest-httpd/releases/download/vRELEASE/ernest_httpd-RELEASE.tar.gz
httpd$ curl -fLO https://github.com/joagre/ernest-httpd/releases/download/vRELEASE/ernest_httpd-RELEASE.tar.gz.sha256
httpd$ sha256sum -c ernest_httpd-RELEASE.tar.gz.sha256
ernest_httpd-RELEASE.tar.gz: OK
```

A release that is not there is refused, `curl: (22) The requested URL returned error: 404`, and writes no file. An archive that is not the one its checksum names says `ern-VERSION.tar.gz: FAILED` and `sha256sum: WARNING: 1 computed checksum did NOT match`, and is not unpacked.

Install Ernest first, under the server's prefix, `/home/httpd/opt/local`, from the archive of the Ernest the server's release was built with. A node runs only what its own build of `ern` compiled and refuses another's: `ern run: /home/httpd/opt/local/lib/ernest_httpd/build/ernest_httpd.erc: compiled by ern 0.14.0, and this is ern 0.14.1; ern build compiles it again`. Then install the server from its unpacked release archive, which `make install` installs as it was compiled:

```console
httpd$ tar -xzf ern-VERSION.tar.gz && cd ern-VERSION
httpd$ make && make install PREFIX=/home/httpd/opt/local
httpd$ cd && ern --version
ern VERSION
httpd$ tar -xzf ernest_httpd-RELEASE.tar.gz && cd ernest_httpd-RELEASE
httpd$ make install PREFIX=/home/httpd/opt/local
httpd$ cd && command -v ernest_httpd
/home/httpd/opt/local/bin/ernest_httpd
```

`ern --version` prints the version alone, the archive being a release's. `make` without a C compiler fails at the helper's line, `make: cc: No such file or directory`, and `ern` without OTP says `ern: erl, of Erlang/OTP 29, is not on the path`. A prefix the user cannot write fails at its first `mkdir`, `Permission denied`.

The server's `make install` puts:

- the launcher in `/home/httpd/opt/local/bin/ernest_httpd`;
- the compiled program under `/home/httpd/opt/local/lib/ernest_httpd/`;
- its documents under `/home/httpd/opt/local/share/doc/ernest_httpd/`.

It replaces an installation there whole. A launcher there of another program's is refused, `/home/httpd/opt/local/bin/ernest_httpd is there already and is not this program's`. A later release installs the same way, from its own unpacked archive. `make uninstall PREFIX=/home/httpd/opt/local` there removes what `make install` put there, as the server's design says.

An installation of 0.1.0, which holds no `package.conf`, is replaced as any other. `make install` then says `cp package.conf /home/httpd/opt/local/lib/ernest_httpd/package.conf` first. A `lib/ernest_httpd` there that holds neither `package.conf` nor `build/ernest_httpd.erc` is refused, `/home/httpd/opt/local/lib/ernest_httpd is there already and holds no installation of ernest_httpd`.

## 5. The directories

The server's directory, `/home/httpd/ernest-httpd`, holds the site, `site/`, the challenge's directory, `acme/`, which certbot writes into, and the access log's, `log/`. Write the site on the development machine from the tag, archive it and copy the archive to the machine. Unpack it there beside the server's directory. Check its largest file against the configuration's caps, and then copy its files under `site/`:

```console
dev$ make site TAG=TAG
dev$ tar -C build/site -czf site-TAG.tar.gz .
dev$ scp site-TAG.tar.gz httpd@ernest-lang.org:
httpd$ mkdir -p ernest-httpd/site ernest-httpd/acme ernest-httpd/log
httpd$ mkdir site-TAG && tar -xzf site-TAG.tar.gz -C site-TAG
httpd$ find site-TAG -type f -size +419430c
httpd$ rsync -a --delete site-TAG/ ernest-httpd/site/
```

`make site` runs on the development machine, which needs `curl` and the network: it downloads the archive of each package's release that `site/package.conf` names. Without a tag it says `make site TAG=v0.x.y: TAG names the release`, and a tag before the site's generator, `v0.9.0 holds no site/`. A download that fails stops it with curl's own line, `curl: (22) The requested URL returned error: 404`. `find` prints nothing; a file it prints is larger than the bound step 6 states, and the step stops there, before the copy. What gives then, fewer connections a listener or a bound above 256 MiB, is the user's to decide.

A later site is unpacked from its own archive and copied the same way, and the server serves it at the next request. `rsync` writes each file under a temporary name beside the one it replaces and renames it over that one, so no file of the site is written in place. `--delete` removes each file the new site no longer holds.

An archive that is not there is refused, `tar (child): site-TAG.tar.gz: Cannot open: No such file or directory`, and a directory made before, `mkdir: cannot create directory 'site-TAG': File exists`; neither changes `site/`.

The node's directory, `node/`, listens on the loopback alone and lists one peer, the operator's directory, `~/ops`. That directory lists the server with its address. A configuration directory opens to its owner alone, so the superuser makes the two and lists each in the other, with the prefix's `ern`, and then gives each to its user:

```console
$ path=/home/httpd/opt/local/bin:$PATH
$ sudo env PATH=$path ern config --config-dir /home/httpd/ernest-httpd/node --listen 127.0.0.1:8654
$ sudo env PATH=$path ern config --config-dir ~/ops
$ sudo env PATH=$path ern config --config-dir /home/httpd/ernest-httpd/node --peer-dir ~/ops
$ sudo env PATH=$path ern config --config-dir ~/ops --peer-dir /home/httpd/ernest-httpd/node
$ sudo chown -R httpd:httpd /home/httpd/ernest-httpd/node
$ sudo chown -R "$USER": ~/ops
```

Each directory lists the other by its name, the server the peer `ops` and the operator `node`. Each one made says so before its public key, `created /home/httpd/ernest-httpd/node`.

These two are refused, and neither refusal changes anything:

- A directory made before, where `--listen` is given: `ern config: --listen is not taken for a directory that exists: ern config changes nothing in /home/httpd/ernest-httpd/node; edit listen in /home/httpd/ernest-httpd/node/ernest.conf`. Where `--listen` is not given, as for `~/ops`, a directory made before is left as it is, and its public key is printed again.
- A peer listed before, with the file's path: `ern config: /home/httpd/ernest-httpd/node/ernest.conf: a peer is named "ops" already; edit its entry there, or remove it and list ops again`.

A directory whose parent is not there is refused, `ern config: /home/httpd/ernest-httpd: no such file or directory`. Make the server's directory first, by the step's fourth command.

A directory made by an `ern` before 0.11 holds the node's own `public-key` in its `ernest.conf`. The server's and the operator's of 0.1.0 are such directories. Remove the line of `"public-key"` from each of the two files, the server's as `httpd` and the operator's as the operator. A peer's `public-key` under `peers` stays.

An `ern` of 0.11 or later refuses such a file, naming it from the working directory. The server at step 8 says `ern run: ernest-httpd/node/ernest.conf: the file has the unknown field public-key`. The operator's shell at step 12 says `ern shell: ops/ernest.conf: the file has the unknown field public-key`.

## 6. The configuration and a first certificate

```console
httpd$ install -m 0644 deploy/config.json ernest-httpd/node/config.json
httpd$ openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 2 \
      -subj /CN=ernest-lang.org -keyout ernest-httpd/node/privkey.pem -out ernest-httpd/node/fullchain.pem
httpd$ chmod 0600 ernest-httpd/node/privkey.pem
```

The certificate is the server's own until certbot's first replaces it, in step 9. It is needed since the server listens on 443 only with a certificate, and certbot's webroot asks the server, on 80, for the challenge. The server refuses these at its start, in step 8, with the status 1:

- a key that others may read, or that its user may not;
- a certificate the server's user cannot read;
- a key that is not the certificate's, `cannot listen on 0.0.0.0:443: /home/httpd/ernest-httpd/node/privkey.pem: not the certificate's key`.

`limits.connections` is 64, counted by listener, and `limits.connections-per-address` is 16. They bound what the two `tls` listeners' 128 connections hold where their clients read nothing, each connection five times the site's largest file over TLS. That stays within 256 MiB while the file is at most 419,430 bytes, 256 MiB divided by 640. For a site that gains a larger file, size the two again by that rule. `timeouts.idle` is 15000, so that an idle connection soon gives back what it holds.

## 7. The shell

Enable the user's linger, and then make podman's directories by `podman info`. The unit needs both, since its `ExecStartPre` runs podman and its `ReadWritePaths` names podman's storage and run directories. The linger keeps the user's systemd instance running. That instance gives podman its run directory, `/run/user/` and the user's number, and the limits of the container's memory, processes and processor. `podman info` makes podman's storage under the user's home, `/home/httpd/.local/share/containers`, and names the two directories:

```console
$ sudo loginctl enable-linger httpd
httpd$ podman info --format '{{.Store.GraphRoot}} {{.Store.RunRoot}}'
/home/httpd/.local/share/containers/storage /run/user/<uid>/containers
```

A podman without the linger says `The cgroupv2 manager is set to systemd but there is no systemd user session available`, and a container it starts takes no `--memory`.

The configuration holds the member `shell`, as *The deployment* gives it. Its `most-at-once` and the slice's `CPUQuota` are sized to this machine, four cores and 8 GB, and a machine of another size sizes its own. `most-at-once` is the machine's memory less the server's, divided by a container's `--memory`, with room left: 40 at 128 MiB, a container at rest holding about 80 MB of it. The slice's `CPUQuota` takes all the cores but one, `300%` of four, so that the server keeps a core of its own, a shell's start taking about 3.6 seconds of one.

Then, as `httpd`:

- Build the image `ernest-shell` from `deploy/Containerfile`, with the shell's start, `deploy/shell-start.sh`, and Ernest's archive beside it, the archive as `ern.tar.gz`.
- Install the shell's wrapper, `deploy/shell.sh`, in the server's directory.
- Install the shell's slice, `deploy/ernest-shell.slice`, in the user's systemd instance.

The visitor's shell runs in a container of the image, through the wrapper and in the slice. The slice holds every container together to three of the machine's four cores. Export the user's run directory as `XDG_RUNTIME_DIR` in a shell of `httpd`'s from here on, since `systemctl --user` needs it:

```console
httpd$ mkdir -p image && cp deploy/Containerfile deploy/shell-start.sh image/
httpd$ cp ern-VERSION.tar.gz image/ern.tar.gz
httpd$ podman build -t ernest-shell image
httpd$ install -m 0755 deploy/shell.sh ernest-httpd/shell.sh
httpd$ install -D -m 0644 deploy/ernest-shell.slice .config/systemd/user/ernest-shell.slice
httpd$ export XDG_RUNTIME_DIR=/run/user/$(id -u)
httpd$ systemctl --user daemon-reload
httpd$ systemctl --user show ernest-shell.slice -p CPUQuotaPerSecUSec
CPUQuotaPerSecUSec=3s
```

A `systemctl --user` without the run directory says `Failed to connect to user scope bus via local transport: $DBUS_SESSION_BUS_ADDRESS and $XDG_RUNTIME_DIR not defined`, and a slice not installed shows `CPUQuotaPerSecUSec=infinity`.

The image holds the two nodes' configuration directories, `a` and `foo`, under `/usr/local/share/ernest-shell/`. Its command is the start, `/usr/local/bin/shell-start`, which copies both into the home, starts `foo` and, once `foo` listens, runs the shell on `a`. A build whose `ernest.conf` did not take the limits stops at that `RUN` step, which exits with 1.

Run the image twice. First give it lines of Ernest from standard input, which it answers. Then run the shell's command through the wrapper, at a terminal of the operator's, as a visitor's session does. At that terminal:

- `1 + 2` answers `3 : Int`.
- `Peer.compute("foo", fn() = 3 + 4, 5000)` answers `Right(7)` from the second node, after `the peer foo connected`.
- `Fs.write(Path("x"), <<1>>, 1000)` answers `Right(Unit)` in the size-capped home.
- `:quit` leaves.

After `:quit`, `podman ps` lists no container. After a terminal closed before `:quit`, the container is gone within a second:

```console
httpd$ printf '1 + 2\nPeer.compute("foo", fn() = 3 + 4, 5000)\n' | podman run -i --rm --network none ernest-shell
httpd$ ernest-httpd/shell.sh -it --rm --network none --read-only --cap-drop=ALL \
      --security-opt=no-new-privileges --userns=nomap --log-driver=none \
      --memory 128m --memory-swap 128m --pids-limit 128 --cgroup-parent=ernest-shell.slice \
      --mount type=tmpfs,destination=/home/shell,tmpfs-size=64m,U=true ernest-shell
httpd$ podman ps
```

Do not leave out the wrapper's run. It is the image's first with `--userns=nomap`, for which podman copies the image's layers, some 4 seconds on the machine. Without it the first visitor's session waits for the copy, and step 11's check of the shell fails, `1 + 2` then nothing more within the time.

While the wrapper's container runs, look at it from a second shell of `httpd`'s, which exports the run directory too. The container keeps no log and stands in the slice, and the slice holds three cores. The slice's `ControlGroup` stands under the user's instance, where systemd reads the name's dash as `ernest.slice` holding `ernest-shell.slice`:

```console
httpd$ podman inspect --format '{{.HostConfig.LogConfig.Type}} {{.HostConfig.CgroupParent}}' $(podman ps -q)
none ernest-shell.slice
httpd$ cat /sys/fs/cgroup$(systemctl --user show ernest-shell.slice -p ControlGroup --value)/cpu.max
300000 100000
```

A slice whose user's instance holds no `cpu` controller has no `cpu.max`, and `cat` says `No such file or directory`.

A start whose `foo` did not listen says `foo did not start`, and the container ends with the status 1.

Without the wrapper, by a command of `podman run` alone, the container outlives its visitor, since `podman run` leaves running a container whose terminal hangs up. Each visitor's stop then leaves one `Up`, which `podman ps` shows. Remove it by `podman rm -f -t 0` and its id. A wrapper run without the linger exits at once, `mktemp: failed to create directory via template`, since `/run/user/` and the user's number is not there.

`U=true` gives the tmpfs to the container's user; without it podman mounts it root's, mode 700, and Erlang, started in it, fails to read its own boot file, `File operation error: eacces. Target: no_dot_erlang.boot`.

## 8. The unit

```console
$ sudo install -m 0644 ~/deploy/ernest-httpd.service /etc/systemd/system/
$ sudo systemctl daemon-reload
$ sudo systemctl enable --now ernest-httpd
$ sudo journalctl -u ernest-httpd
```

An operator in the group `adm` or `systemd-journal` reads the journal without `sudo`. The journal says `listening on 127.0.0.1:8654`, the node's own listener. Then it names the server's listeners in the configuration's order, each with its kind: `listening on 0.0.0.0:443 (tls)`, `listening on :::443 (tls)`, `listening on 0.0.0.0:80 (redirect)` and `listening on :::80 (redirect)`.

A start that fails is said too:

- A configuration the server refuses, with its field: `/home/httpd/ernest-httpd/node/config.json: listeners[0].key must be readable by the program's user alone: "/home/httpd/ernest-httpd/node/privkey.pem"`.
- A port another server holds: `cannot listen on :::443: address already in use`.
- A directory of `ReadWritePaths` that does not exist, step 7's `podman info` not yet run. systemd says it: `Failed to set up mount namespacing`, the status `226/NAMESPACE`.

The journal holds a line for each visitor's shell the caps decide, with no address: `a shell started, 3 running` or `a shell was turned away by shell.most-at-once, 6 running`. The line is the one of the server's design's *The sessions*. `journalctl -u ernest-httpd -o cat | grep -c 'by shell.most-at-once'` counts the shells that `shell.most-at-once` turned away.

The unit binds 80 and 443 as no root by `AmbientCapabilities=CAP_NET_BIND_SERVICE`, a capability that goes with systemd; a server without it says `cannot listen on 0.0.0.0:443: permission denied: a port below 1024 needs CAP_NET_BIND_SERVICE`. A server run without systemd binds the two ports by `setcap cap_net_bind_service=+ep` on the BEAM binary `erl` runs, `/usr/local/lib/erlang/erts-*/bin/beam.smp`, the binary itself and not a link to it. Without systemd, that is done again at each install of OTP. A file capability puts the binary in secure-exec mode, which drops `LD_LIBRARY_PATH` and the like. authbind and privbind, root's helpers in front of `ern`, are not used.

The unit's `ExecStartPre` runs `podman system migrate` as `httpd`. It ends podman's pause process of the instance before, whose private `/tmp` the restart deleted. Without it a visitor's shell after a restart fails with `container create failed (no logs from conmon)`, and the journal has conmon's `Failed to generate random path for console-socket`.

After a change of the node's peers, run `systemctl reload ernest-httpd`, which reads them again, `ern reload`, and nothing of `config.json`. After a change of `config.json`, run `systemctl restart ernest-httpd`. `systemctl stop ernest-httpd` ends the server in order, each shell closed with 1001. It then removes every container of `httpd`'s, `ExecStopPost`, so that `podman ps -a` lists none after a stop, nor after a server that died and was started again.

The rule of `sudo` gives `httpd` the unit's stop, start and restart and its journal, and nothing else. The superuser installs it once, checked before and after:

```console
$ sudo visudo -cf ~/deploy/sudoers
$ sudo install -m 0440 ~/deploy/sudoers /etc/sudoers.d/ernest-httpd
$ sudo visudo -c
httpd$ sudo -n -l
```

`visudo -cf` says the file `parsed OK`, and `visudo -c` says so of `/etc/sudoers` and of each file it includes, `/etc/sudoers.d/ernest-httpd` among them. A rule it refuses is said by its file, line and column and `syntax error`, with the status 1, and is not installed. `sudo -n -l` lists the five commands under `(root) NOPASSWD:`.

From then on `httpd` stops, starts and restarts the server and reads its journal through the rule. Write each command exactly as the rule writes it, the unit by its full name, `ernest-httpd.service`, since `sudo` matches the command line whole and takes no other:

```console
httpd$ sudo systemctl restart ernest-httpd.service
httpd$ sudo journalctl -u ernest-httpd.service --no-pager -n 100
```

A command line the rule does not hold, `sudo systemctl restart ernest-httpd` or `sudo systemctl status ernest-httpd.service`, asks for `httpd`'s password, and with `-n` says `sudo: a password is required`; it runs nothing.

## 9. The certificate

One certificate names the four hosts, issued by certbot in webroot mode against the challenge's directory, which the server's redirect listener serves on 80. The deploy hook, installed first, copies it into the node's directory, and the server's listeners serve it within 2 minutes, with no restart:

```console
$ sudo install -D -m 0755 ~/deploy/certbot-deploy.sh /etc/letsencrypt/renewal-hooks/deploy/ernest-httpd.sh
$ sudo certbot certonly --webroot -w /home/httpd/ernest-httpd/acme --cert-name ernest-lang.org \
      -d ernest-lang.org -d www.ernest-lang.org -d ernest-lang.se -d www.ernest-lang.se
$ sudo certbot renew --dry-run
```

Where `certbot --version` says a release before 3.2, run the hook once by hand, `sudo /etc/letsencrypt/renewal-hooks/deploy/ernest-httpd.sh`. certbot 3.2 and later runs the hook after the issue itself, and an earlier one runs the hooks of the directory only at a renewal. A name that does not lead to the server fails its challenge, `Invalid response from http://ernest-lang.se/.well-known/acme-challenge/...`, or `Connection refused` where nothing listens on 80.

## 10. The access log

```console
$ sudo install -m 0644 ~/deploy/logrotate /etc/logrotate.d/ernest-httpd
$ sudo logrotate -d /etc/logrotate.d/ernest-httpd
```

`logrotate -d` says `considering log /home/httpd/ernest-httpd/log/access.log` and rotates nothing; a line of the file it refuses begins with `error:` and names the line, `unknown group 'httpd'` where step 2 did not make the user.

## 11. The smoke test

From the unpacked server archive, as `httpd`, on the configuration the server runs:

```console
httpd$ cd ernest_httpd-RELEASE && make smoke HOST=ernest-lang.org CONFIG=/home/httpd/ernest-httpd/node/config.json
https://ernest-lang.org:443/ answers 200: ok
http://ernest-lang.org:80/ answers 301 to https://ernest-lang.org/: ok
https://ernest-lang.org:443/ for www.ernest-lang.org answers 301 to https://ernest-lang.org/: ok
https://ernest-lang.org:443/ for elsewhere answers 421: ok
https://ernest-lang.org:443/shell/client.js answers 200 as text/javascript; charset=utf-8: ok
https://ernest-lang.org:443/shell/session runs 1 + 2 and closes with 4004 at a stop: ok
```

The smoke test reads the checks it runs from the configuration `CONFIG=` names. It checks every rule of the configuration but the file system's, since the files those rules name are the machine's. A configuration it refuses is said with its path, `smoke: /home/httpd/ernest-httpd/node/config.json: listeners is required`. The configuration's `shell` gives the last two lines, the client's and the shell's. A server of 0.2.0 or before ignores `CONFIG=` and reads its archive's own `deploy/config.json`, which holds no `shell`, so the shell's two checks do not run.

A check that fails says what came, and `make smoke` then exits with an error:

- `failed: connection refused` where nothing listens.
- `failed: TLS client: ... Bad Certificate ...` where the certificate is still step 6's, as for up to 2 minutes after step 9, or names another host.
- For the shell, `failed: output "..." then ErnestHttpd.WebSocket.Close(code = Some(4003), reason = "")` where no session is free.
- For the shell, the output podman wrote before the session closed, where the container did not start.

A visitor's session the server started, the shell of the site's page, holds the container's caps, which step 7's terminal does not show, since the server's unit starts that container. A line typed there reads its memory, its swap, its processes and the map of its users:

```console
> Either.map(Os.run(Os.command("cat", ["/sys/fs/cgroup/memory.max", "/sys/fs/cgroup/memory.swap.max", "/sys/fs/cgroup/pids.max", "/proc/self/uid_map"]), 5000), fn(done) = String.fromUtf8Lossy(done.stdout))
Right("134217728\n0\n128\n         0          1      65536\n") : Either(Io.Error, String)
```

That is 128 MiB of memory, no swap and 128 processes, and the container's root is the first of the user's subordinate numbers, `1` of podman's namespace. A map that names the user's own number, `id -u`'s, as its second, `0 1001 1` where `httpd` is 1001, has `httpd` itself as the container's root: the command without `--userns=nomap`.

## 12. Looking in

The operator's shell attaches to the server's node from the operator's directory, as the deployment guide of the installation, `share/doc/ernest/guide/deployment.md`, shows in its section 5, with an `ern` of the same archive as the server's. Install that `ern` as the operator, under a prefix of the operator's own, `~/opt/local`, as step 4 does under the server's, since the operator may not read the server's home. It runs on the OTP step 3 installed for both. The superuser gives the archive, and the prefix's `bin` goes first on `PATH`:

```console
$ cd && export PATH=$HOME/opt/local/bin:$PATH
$ sudo install -o $USER -g $USER -m 0644 /home/httpd/ern-VERSION.tar.gz ~/
$ tar -xzf ern-VERSION.tar.gz && cd ern-VERSION
$ make && make install PREFIX=$HOME/opt/local
$ cd && ern --version
ern VERSION
```

`ern --version` prints step 4's line, the same version. Each command fails as step 4's do, and `install` without the archive says `cannot stat '/home/httpd/ern-VERSION.tar.gz': No such file or directory`. A shell begun later exports the `PATH` again, or puts `PATH=$HOME/opt/local/bin:$PATH` in front of the `ern` line. Then the attach:

```console
$ ern shell --config-dir ~/ops --attach node
the peer node connected
> :processes
> :quit
```

The shell's start line follows the peer's, naming the session and step 4's version. At a terminal the peer's line has no time; where standard error is no terminal, it begins with the moment the peer connected, in UTC, `2026-11-28T11:43:24.774Z the peer node connected` (report §11.2). `:processes` lists the server's processes, each by the site its spawn is written in, with its line, and what it does:

- the entry process, `ErnestHttpd.main`, receiving;
- the access log, spawned in `ErnestHttpd.AccessLog.start`, and the sessions, in `ErnestHttpd.Sessions.start`;
- each listener, spawned in `ErnestHttpd.listening`, and its acceptor, in `ErnestHttpd.Listener.serve`;
- a connection for each socket a listener holds, spawned in `ErnestHttpd.Listener`;
- the sockets and listeners themselves, `Tcp.accept`, and `Tcp.listen` or, over TLS, `Tcp.listenTls`.

A visitor whose shell runs has a session, spawned in `ErnestHttpd.Sessions`, its program, `Os.startTerminal`, and its reader and its writer, spawned in `ErnestHttpd.Session`. While the visitor's page is attached, the page's connection is a shell with its reader, spawned in `ErnestHttpd.Shell.serve`. `:quit` leaves, and the server runs on. An attach that fails says why. Where the server is not running it says `ern shell: the peer node is unreachable, or refused this node's key or its floor`. Where step 5 did not list the server it says `ern shell: the peer node is not listed`.

## A new site

Step 5's site again, on the development machine and as `httpd`:

1. Write the site from the new tag and copy its archive.
2. Unpack it, check its largest file and copy its files under `ernest-httpd/site/` by `rsync`, which removes the files the new site no longer holds.
3. Run step 11's smoke test.

It takes no restart and no `sudo`: the server serves a file at the next request. Where a check fails, the way back is the last site's unpacked directory, which stays beside the new one, copied the same way. A package's new release is *A new site* from the tag the site stands on, once `main`'s `site/package.conf` names it.

## A new Ernest

As `httpd`:

1. Do step 4 again. Fetch, check and install Ernest, and then install the server again from its archive, since an installed program runs under the `ern` that built it.
2. Build step 7's image again with the new archive as `ern.tar.gz`, and run it as step 7 runs it, the wrapper's run among them. Without that run, step 11's check of the shell fails while podman copies the image's layers.
3. Restart the unit through the rule of step 8.
4. Run step 11's smoke test.

Then the operator installs the operator's own `ern` of step 12. Where a check fails, the way back is the same steps with the last release's archive, which stays in `httpd`'s home.

## A new server

As `httpd`: step 4's server, fetched, checked and installed from its archive; the unit restarted through the rule of step 8; and step 11's smoke test from the new archive. A release built on another Ernest than the one installed is *A new Ernest* as well. Where a check fails, the way back is `make install` from the last release's unpacked archive, which stays in `httpd`'s home, and a restart.

## A changed configuration

Commit a change to `site/deploy/config.json` here, copy it as step 2 copies the files, and install it as step 6 installs it. Restart the unit through the rule of step 8, since the server reads the file only at its start. Then run step 11's smoke test. A changed wrapper or slice is installed as step 7 installs it, and a changed `Containerfile` or `shell-start.sh` builds the image again. A changed unit, hook, rotation or rule of `sudo` is the superuser's, installed from `~/deploy/` as steps 8, 9 and 10 install them, the unit followed by `sudo systemctl daemon-reload` and its restart. Where a check fails, the way back is the last commit's file, copied and installed the same way.
