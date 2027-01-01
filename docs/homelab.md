# Running it on a home server

**English** · [Polski](homelab.pl.md)

The bridge has to run all the time, so a small server that is always on suits it better than a PC. This works on ZimaOS, CasaOS and any x86-64 Linux with Docker. ARM boards such as a Raspberry Pi aren't supported, because signal-cli ships its native library only for x86-64. Older processors work: the image uses signal-cli's Java version, which needs no AVX2.

The control panel stays on the server's own `127.0.0.1`, so nobody else on your network can reach it. You open it from your computer through SSH.

## 1. Prepare the server

On ZimaOS, turn on SSH in Settings first. Then, from your computer:

```sh
ssh user@server
sudo mkdir -p /DATA/AppData/onlysignal/config /DATA/AppData/onlysignal/data
sudo chown -R 1000:1000 /DATA/AppData/onlysignal
sudo chmod 700 /DATA/AppData/onlysignal
```

## 2. Build and start it

Copy the project to the server and build it there:

```sh
rsync -a --exclude .git --exclude /onlysignal --exclude /dist ./ user@server:onlysignal/
ssh user@server
cd onlysignal/packaging
sudo docker compose up -d --build
```

Change `TZ` in `packaging/docker-compose.yml` to your time zone first, and the two `/DATA/AppData/...` paths if your server keeps app data elsewhere.

## 3. Open the panel

From your computer:

```sh
DOCKER="sudo docker" scripts/remote-panel.sh user@server
```

Leave out `DOCKER=...` if your user may run docker without sudo. Set up the bridge as described in the README.

## Moving a bridge that already runs on your PC

Your accounts, Signal groups and logins can move along, so you don't have to set anything up again. **Never let both run at the same time**: two copies of the same accounts confuse Signal and WhatsApp, and can unlink them.

```sh
systemctl --user disable --now onlysignal
rsync -a ~/.config/onlysignal/config.yaml user@server:/tmp/os-config/
rsync -a --exclude panel-token ~/.local/share/onlysignal/ user@server:/tmp/os-data/
ssh user@server 'sudo cp -a /tmp/os-config/. /DATA/AppData/onlysignal/config/ &&
  sudo cp -a /tmp/os-data/. /DATA/AppData/onlysignal/data/ &&
  sudo chown -R 1000:1000 /DATA/AppData/onlysignal && rm -rf /tmp/os-config /tmp/os-data'
```

Then start it on the server as in step 2. Once it works, delete the copy on your PC, since it still gives access to your accounts: `rm -rf ~/.local/share/onlysignal`.

## Day to day

| | |
|---|---|
| Status | `sudo docker exec onlysignal onlysignal status` |
| Logs | `sudo docker logs onlysignal` |
| Update | Copy the new code over, then `sudo docker compose up -d --build` in `packaging` |
| Settings | Edit `/DATA/AppData/onlysignal/config/config.yaml`, then `sudo docker restart onlysignal` |
| Send yourself a message | `sudo docker exec onlysignal onlysignal tell "Backup finished"` |

Until January 2027 the program was called `only-signal`. To update from that version, first run `sudo docker stop only-signal`, `sudo docker rm only-signal` and `sudo mv /DATA/AppData/only-signal /DATA/AppData/onlysignal`.

There are no desktop notifications on a server. Docker marks the container *unhealthy* when Signal or signal-cli stops working, and the ZimaOS dashboard shows it. Problems with a network still arrive as Signal messages.

Back up `/DATA/AppData/onlysignal` only to a place that is as private as the server. Anyone with that folder can read and send messages as you.
