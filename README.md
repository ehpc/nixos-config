# nixos-config
My NixOS configurations

Common system CLI tools, including OpenSSL (`openssl`), are declared in
`modules/system-packages.nix` and installed on the system PATH after a rebuild.
VPN support uses Amnezia VPN; sing-box is not installed or enabled.

Launch JACK applications with `pw-jack <application>`; PipeWire no longer sets
a global JACK `LD_LIBRARY_PATH` override. Restart existing sessions to clear the
old environment after rebuilding.

The stable OS inputs track NixOS 26.11, Home Manager release-26.11, and
nix-darwin-26.11. `stateVersion` values stay unchanged during upgrades: they
control persistent-data compatibility, not the installed release.

## omp settings

`home-manager/programs/omp.nix` declares the saved omp preferences and installs
omp for the NixOS user. Home Manager restores `~/.omp/agent/config.yml` on every
activation, including a rebuild or a fresh installation using this flake:

```sh
sudo nixos-rebuild switch --flake .#ehpc-desktop
```

The config remains a writable regular file so omp's settings UI and
`omp config set` still work. Rebuilds overwrite interactive changes with the
declared values; edit `settings` in the module to make changes permanent.
Unspecified settings retain omp's defaults. Credentials, sessions, and caches
are not included; log in again after reinstalling.

Keep the module tracked in Git with the rest of this configuration so it is
included when rebuilding or cloning the flake for a reinstall.

The transcript hides thinking blocks and model-initiated tool calls/results,
leaving the conversation visible (`hideThinkingBlock = true` and
`display.toolActivity = "hidden"`). These are display preferences only:
model reasoning stays enabled and token usage is unchanged.

Model routing is Codex-first: Sol handles the main agent, planning, and review;
Terra handles routine subagents and vision; Luna at low reasoning effort handles
small helpers and judging. Astra is reserved for the `slow` role. The default
failure fallback is OpenRouter GLM 5.3 Flash; `slow` tries full GLM 5.3 first.
OpenRouter's `:floor` routing prioritizes cheaper eligible endpoints, including
flex tiers, but does not impose a price cap or guarantee latency.

`find.enabled = "on"` keeps semantic search available with the prompted Codex
judge; native box-location judgments are unavailable. Image generation stays on
Codex without a cross-provider fallback. Codex subscription allowance is not
billed at API token prices; OpenRouter fallback requests spend OpenRouter credits.

## Official Herdr app and iPhone access

`home-manager/programs/herdr.nix` installs the official Herdr app 0.1.18 and
herdr-core 0.1.23 from pinned, checksum-verified releases in
`packages/herdr-app` and `packages/herdr-core`. Updates are made through Nix,
not the apps' mutable installers. `hc`, `herdr-core`, and `herdr-app` also have
managed launchers in `~/.local/bin`.

When migrating from unmanaged launchers or systemd units, first move conflicting
symlinks to unused backup paths, then rebuild. Home Manager's
`backupFileExtension` only backs up regular files, not unmanaged symlinks.

The `herdr-core` user service starts the runtime at boot. Core manages its own
transient systemd services and terminal holders; the startup unit deliberately
does not stop them on a Home Manager switch. User lingering keeps the user
manager running without a desktop login. Check with:

```sh
systemctl --user status herdr-core
hc server status
hc ls
```

Install the official Herdr iPhone app (`https://apps.apple.com/app/id6828898364`)
and connect over Tailscale SSH to `ehpc@ehpc-desktop.badger-procyon.ts.net`
(port 22; Tailscale IPv4 `100.65.87.87`). Both phone and desktop must be signed
in to Tailscale. The phone talks to herdr-core, not the old Herdr TUI server.
This path needs no web server, passkey, HTTPS certificate, or Tailscale Serve.

Tailscale SSH must have a control-plane SSH rule allowing the phone's identity
to log in as `ehpc`, plus network permission for TCP 22. Local Nix's `--ssh`
flag enables the server but cannot create those tailnet access rules. The
desktop currently uses `tag:secure`; scope any SSH grant to the intended user
and destination tag, not all users or root.

Start a new OMP terminal with:

```sh
hc run --bg --name omp-phone --cwd ~/nixos-config omp
hc read omp-phone --lines 40
hc attach omp-phone
```

Detach with Ctrl+\\. Saved OMP conversations can be resumed in a new terminal,
but running agents from Herdr TUI cannot be transferred into herdr-core.
Closing a client does not end terminals; reboot still ends running programs.

Herdr TUI, wherdr, its plugin, and the port-7683 Serve route are no longer part
of this configuration. Historical state under `~/.config/herdr` and
`~/.local/share/wherdr` is retained; removing the old services does not erase it.

## Display power saving

`home-manager/settings/dconf.nix` sets GNOME's idle timeout to 15 minutes.
GNOME uses monitor power saving (DPMS) after inactivity; the PC does not
automatically suspend on AC power, keeping herdr-core and agents available.
Applications that inhibit GNOME idle handling can delay display power saving.
A monitor's standby LED may remain lit even when DPMS is off; this is not a
full mains-power shutdown.

## Rebuild authentication from a phone

`modules/security.nix` gives this exact invocation a 24-hour sudo inactivity
timeout shared across terminals:

```sh
sudo /run/current-system/sw/bin/nixos-rebuild switch --flake 'path:/home/ehpc/nixos-config#ehpc-desktop'
```

Apply the policy with that command using the existing password prompt. The
first matching invocation after activation may require authentication again
to establish the shared cache. Each successful use refreshes its 24-hour
timeout; rebooting or running `sudo -K` clears the cache.

Other sudo commands retain their existing 30-minute, per-terminal timeout.
Different rebuild arguments, including relative flake paths, do not receive
the longer timeout. No permanent `NOPASSWD` permission is granted.

This remains root-equivalent access: anyone able to edit this configuration
and use the authenticated rebuild can install arbitrary root activation code.
Restrict Tailscale SSH access to the intended identities and local user account.

## Wi-Fi stability workaround

`modules/network.nix` declares `wifi-stability.service` for `ehpc-desktop`.
At boot and when restarted, it pins the existing NetworkManager profile
`TS-m8HB` (`6ba4853b-ef52-4935-8fe8-002c1e5068b2`) to its 2.4 GHz radio
(`60:CE:41:02:69:14`), avoiding roaming onto the failing 5 GHz connection.
It also restarts with NetworkManager. The command updates the saved profile
without reconnecting the active connection or changing power-saving settings.
Wi-Fi credentials remain in NetworkManager, never in the Nix store.

The profile must already exist with that UUID; this service does not provision
Wi-Fi credentials on a fresh installation. After applying the configuration,
check `systemctl status wifi-stability`.

To remove the pin, first remove or change the service in `modules/network.nix`
and rebuild, then clear both properties and reconnect. This permits 5 GHz
roaming again and may reintroduce the failures:

```sh
nmcli connection modify uuid 6ba4853b-ef52-4935-8fe8-002c1e5068b2 \
  802-11-wireless.band "" 802-11-wireless.bssid ""
nmcli connection up uuid 6ba4853b-ef52-4935-8fe8-002c1e5068b2
```

## Updating AI tools

omp, Claude Code, Codex, and the standalone ONNX Runtime come from the
shared `nixpkgs-unstable` input. Updating that input also updates unrelated
unstable desktop and audio packages; the stable NixOS input is separate.
The current refresh uses nixpkgs revision
`c555305170f8bdcc9d420912c04cdf3d6d61d08c`.

The official Herdr app and herdr-core, Playwright CLI, and audio-separator have
explicit version and source
hash pins in their respective `packages/*/flake.nix` files. Update those pins
and dependency hashes as well as refreshing their local flake inputs.
The audio-separator overlay uses the stable Python package set; its Python
ONNX dependency is distinct from the separately installed unstable ONNX Runtime.

The pinned tool releases are Herdr app 0.1.18, herdr-core 0.1.23,
Playwright CLI 0.1.25, and audio-separator 0.49.1. The refreshed unstable input
provides OMP 19.4.0, Claude Code 2.1.332, Codex 0.172.0, and ONNX Runtime 1.27.1.
Build before switching; a completed build alone does not upgrade running
programs. Keep important agent sessions running and restart their clients only
when convenient. The iPhone app is updated separately through the App Store.

The herdr-core boot unit starts the upstream-managed runtime without stopping
it on Home Manager switches. Closing a desktop or phone client leaves agents
running; rebooting still ends their programs.

Apply the updated toolchain with the exact rebuild command documented above.
Then run `hc server restart` using the newly installed core client to pick up
the new runtime without ending existing terminals.
Restart existing agent applications when convenient to use their new binaries.
