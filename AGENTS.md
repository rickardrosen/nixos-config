# NixOS Configuration - System Documentation

This repository contains NixOS system configurations for multiple machines.

## Repository Structure

```
nixos-config/
├── machines/
│   ├── framework/     # Framework laptop configuration
│   └── nuc/          # NUC desktop configuration
├── flake.nix         # Flake configuration
└── flake.lock        # Flake lock file
```

## Machine: Framework Laptop

**Location**: `machines/framework/`

### System Specifications
- **Hostname**: framework
- **Kernel**: Latest Linux kernel (`pkgs.linuxPackages_latest`)
- **Boot**: systemd-boot with EFI support
- **Hibernation**: Configured with 96GB swapfile at `/swap/swapfile`
  - Resume device: `/dev/disk/by-uuid/9152d066-aff6-490f-b831-d727c26b82aa`
  - Resume offset: `5889077`

### Power Management

The system uses **auto-cpufreq** for automatic CPU frequency scaling:
- **Service**: `services.auto-cpufreq.enable = true`
- **Configuration**: `configuration.nix:112-124`
- **Behavior**:
  - **Battery mode**: `powersave` governor, auto turbo
  - **AC power**: `performance` governor, auto turbo
  - **Important**: Power profiles daemon is explicitly disabled (`power-profiles-daemon.enable = false`)

### Desktop Environment

**Primary Window Manager**: Niri (`programs.niri.enable = true`)
- Display Manager: ly (`services.displayManager.ly.enable = true`)
- Also available: Hyprland and COSMIC Desktop
- Xwayland support enabled via COSMIC

**Waybar** is enabled system-wide (`programs.waybar.enable = true`)

### GeForce NOW

Flatpak is enabled on the Framework (`services.flatpak.enable = true`). NVIDIA's
official Linux client is installed per user from NVIDIA's own Flatpak repository.
After rebuilding the Framework configuration, run as `rickard` (without sudo):

```bash
flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak remote-add --user --if-not-exists GeForceNOW https://international.download.nvidia.com/GFNLinux/flatpak/geforcenow.flatpakrepo
flatpak install --user GeForceNOW com.nvidia.geforcenow
flatpak run com.nvidia.geforcenow
```

Flathub provides the runtimes; NVIDIA's repository provides the app. Update with
`flatpak update --user`. Installation instructions: https://www.nvidia.com/en-us/geforce-now/download/

### Audio
- **PipeWire** with PulseAudio compatibility
- WirePlumber for session management
- Custom service to disable audio auto-mute: `systemd.services.disable-audio-auto-mute`

### Authentication & Security

**YubiKey Integration**:
- Two YubiKeys configured:
  - **YubiKey 5C Nano** (Serial: 33890039) - Permanently inserted, corporate access
  - **YubiKey 5C NFC** (Serial: 30635716) - Backup/mobile corporate access
- Smart card support via pcscd (PIV/CCID)
- Auto-lock on YubiKey removal (udev rule)
- TPM 2.0 enabled

**Local authentication**:
- Login, screen unlock, and sudo use standard password authentication.
- YubiKeys and their PINs are for corporate access via PKCS11/PIV.
- The earlier YubiKey-based local PAM setup was retired. Do not re-enable it
  when changing greeters or screen lockers.

**Historical local YubiKey PIV setup (retired)**:
The following certificates and scripts describe the former local authentication
setup, not the corporate credential provisioning process. Do not run these scripts
against corporate keys or assume these certificate details describe corporate access.

- Both YubiKeys configured with PIV certificates in slot 9E (Card Authentication)
- Certificates use `CN=rickard` (matches username for consistency)
- Management keys stored on YubiKeys, protected by PIN (no need to remember hex keys!)
- Certificates listed in `~/.eid/authorized_certificates` (checked by pam_p11)
- Scripts available:
  - `~/setup-yubikey-piv.sh <serial>` - Provision new YubiKeys (10 year certs)
  - `~/renew-yubikey-cert.sh <serial>` - Renew certificate and auto-update authorized_certificates
  - `~/standardize-cert-cn.sh <serial>` - Update certificate CN to match username

**Important**: The `renew-yubikey-cert.sh` script automatically updates `~/.eid/authorized_certificates` with both YubiKey certificates after renewal

### Lid Switch Behavior
- **Docked**: ignore
- **On battery**: suspend
- **External power**: lock

### Networking
- NetworkManager enabled
- Hostname: "framework"
- Timezone: Europe/Stockholm

### Virtualization
- **Podman** enabled with Docker compatibility
- Default network DNS enabled for container communication

### Window Managers Available
1. **Niri** (primary) - Scrollable tiling Wayland compositor
2. **Hyprland** - Dynamic tiling Wayland compositor
3. **COSMIC** - COSMIC Desktop Environment

### System Packages

Key installed packages:
- **Editors**: helix
- **Terminals**: kitty, ghostty
- **Browsers**: google-chrome
- **Launcher**: fuzzel
- **Lock/Idle**: swaylock, swayidle, hyprlock
- **Notifications**: swaynotificationcenter (swaync)
- **Shell**: fish (with plugins: done, fzf-fish, forgit, hydro, plugin-git, grc)
- **Audio tools**: pavucontrol, pamixer, wpctl (WirePlumber), pwvucontrol
- **Bluetooth**: bluez, bluez-tools, bluetuith
- **YubiKey**: yubioath-flutter, opensc, yubico-piv-tool, yubikey-manager
- **Niri tools**: niriswitcher, xwayland-satellite
- **Wayland tools**: swww, wl-clipboard, cliphist
- **Screen tools**: sunsetr, brightnessctl, hyprshot, hyprpaper, hyprsunset
- **Development**: devenv, nodejs, code-cursor
- **Calendar**: gcalcli, libnotify

### Nix Configuration
- Flakes enabled
- Nix command enabled
- Trusted users: root, rickard
- Automatic garbage collection: weekly (delete older than 7 days)
- Auto-upgrade enabled from flake `#framework`

### User Account
- **Username**: rickard
- **Shell**: fish
- **Groups**: podman, networkmanager, wheel (sudo)

### State Version
- **25.05** (NixOS unstable/testing)

## Machine: NUC

**Location**: `machines/nuc/`

The NUC is the always-on home server. Besides being a Sway desktop, it runs the
smart-home stack: Home Assistant (`services.home-assistant`), the Matter server
(`services.matter-server`), and a Caddy reverse proxy exposing HA at
`https://gg26c.duckdns.org` (external, DuckDNS) and `http://nuc.local` (internal).

### Home Assistant — climate control

The entire HA setup lives inline in `machines/nuc/configuration.nix` under
`services.home-assistant.config` (helpers, template sensors, scripts, automations).

**Guiding philosophy: cooling-only, and keep it simple.**
Winter heat is handled by water-based subfloor heating on both floors and is **not**
managed by HA — high-thermal-mass concrete walls hold heat easily. The house is SW-facing
with large windows, so the real problem is summer cooling of the main floor (sun load) and
the basement bedroom (heat leak from the adjacent heater/laundry room).

**Hardware & integrations:**
- **AC** — two Mitsubishi inverter heads via MELCloud (`melcloud_home` component):
  `climate.basement_ac` and `climate.living_room_ac`. Cooling only. MELCloud is a laggy,
  rate-limited **cloud** API, so control is set-and-hold (few writes), never rapid toggling.
- **ERV** — Tuya-local (`localtuya`), exposes fan speeds and a heat-exchange **bypass**
  driven by `number.smart_erv_erv_bypass_start_temp_x` (start temp X) and
  `..._erv_bypass_range_y` (range Y). Bypass opens when outdoor air is in the cool band
  `[X, X+Y]`, i.e. only when OA is below indoor → incoming air always *aids* cooling.
- **Room sensors ("alpstuga")** — the source of truth for room temperature/humidity, since
  the AC units' internal return-air sensors are miscalibrated:
  - `sensor.alpstuga_air_quality_monitor_temperature` = **main floor**
  - `sensor.alpstuga_air_quality_monitor_temperature_2` = **basement**
  - `_2` variants of humidity / CO₂ / PM2.5 exist per location too.
- **LK Systems** — custom-built component (`lksystems`, patched at build time in
  `configuration.nix`). Exposes the basement bathroom humidity sensor as
  `sensor.ff_82_54_7f_7c_90_humidity` (MAC-address-style entity id — the
  `postPatch` strips a MAC-looking friendly name, but doesn't rename the entity id
  itself), used as an ERV Boost trigger below.

**AC control model (Versatile Thermostat, migrated 2026-07-20):** each Mitsubishi head
(`climate.basement_ac`, `climate.living_room_ac`) is wrapped by a Versatile Thermostat
`over_climate` entity (`climate.basement`, `climate.living_room`), **configured in the HA
UI** (Settings → Devices & Services → Versatile Thermostat), not in Nix. VT modulates the
underlying unit's setpoint toward the alpstuga room reading — fed in as VT's external
sensor via the Nix-defined `sensor.ac_{basement,main_floor}_control_temperature` (20-min
smoothed filter sensors) — instead of the AC's own miscalibrated internal sensor, avoiding
on/off short-cycling. What Nix still owns: those two filter sensors, plus observability
(`ac_*_action`, `_run_time_today`, `_starts_today`, `_starts_last_hour`, and the
short-cycling trend binary sensors) — all read `hvac_action` off the **VT entities**
(`climate.basement`/`climate.living_room`), not the raw MELCloud ones, confirmed
2026-07-25 that `melcloud_home` doesn't expose `hvac_action` at all.

**ERV ↔ AC coordination:** none needed. Because the bypass window only opens when OA is
cooler than indoor, free cooling and mechanical cooling always push the same direction — an
earlier `erv_ac_staged_cooling` arbitration automation was removed as unnecessary
complexity. The ERV bypass pre-cools the thermal mass on cool nights (OA usually drops below
18°C); the AC handles daytime sun-load peaks.

**ERV fan speed: fully automatic, no dial.** There is deliberately no `input_select` for
ERV mode — nothing to pick or maintain. Priority, highest first:
1. **Boost (Speed 10)** — any of 7 air-quality triggers (CO₂/PM2.5/humidity on both
   alpstuga rooms + the LK bathroom humidity sensor). Always wins.
2. **Low (Speed 2)** — house empty 15+ min (`zone.home`). OVK's minimum-airflow
   requirement only applies while occupied, so dropping below it while empty is fine —
   this is just enough flow to avoid duct/mould issues, not a compliance concern.
3. **Baseline (`sensor.erv_baseline_speed`)** — **Speed 6** whenever either AC is actively
   cooling or outdoor temp is below 13°C (protects heat-recovery efficiency: slower air
   spends more time in the exchanger core); **Speed 8** otherwise (quieter than 6 *and*
   moves more air — a deliberate DC-fan noise-curve quirk — but costs a bit of that
   efficiency, so only used when there's no heat/cool worth recovering). 6 is also the
   OVK-certified minimum for this house, tuned by the installer to just pass inspection.

**Helpers (`input_*`):** none — AC tuning (target temp, hysteresis, regulation) now lives
entirely in each VT entity's UI config (`.storage`), not as Nix `input_*` helpers.

**Automations:**
- `script.erv_set_speed` — takes a `speed` field (e.g. `"Speed 10"`) and applies it to both
  ERV fan selects; called directly by each automation below (not via a reactive
  middleman) so HA's Logbook attributes the fan-speed change to the real deciding
  automation.
- `erv_boost_on_poor_air` — auto-Boost on high CO₂ / PM2.5 / humidity; independent of
  cooling.
- `erv_low_when_empty` — occupancy-based Low mode via `zone.home` (outranked by an active
  Boost).
- `erv_apply_baseline` — re-asserts `sensor.erv_baseline_speed` (or Low, if the house is
  empty) whenever nothing overrides: air recovers from Boost, occupancy returns, either
  AC's cooling state changes, outdoor temp crosses 13°C, or a periodic safety-net recheck.
- `sensor.erv_mode_reason` — plain-language "why is the ERV doing this right now" template
  sensor (reads the actual fan-speed entity plus live conditions), independent of Logbook
  digging.
- `erv_bypass_window_auto` — computes bypass X/Y from indoor temps and writes them to the
  Tuya ERV (write-on-change only, indoor-aware safety to disable bypass when already cool).

**Verifying changes:** `nix eval .#nixosConfigurations.nuc.config.services.home-assistant.config`
checks the config evaluates; deploy with `nixos-rebuild`; then in HA Developer Tools verify
`climate.basement_ac` / `climate.living_room_ac` react and check Settings → Logs for template
errors.

## Flake Configuration

The system uses Nix flakes for reproducible builds. Main branch is `main`.

### System Upgrade
Auto-upgrade is configured to run automatically:
```nix
system.autoUpgrade = {
  enable = true;
  flake = "/etc/nixos#framework";
  flags = [ "--update-input" "nixpkgs" ];
}
```

## Common Tasks

### Rebuilding the System
```bash
sudo nixos-rebuild switch --flake /etc/nixos#framework
```

### Testing Configuration Changes
```bash
sudo nixos-rebuild test --flake /etc/nixos#framework
```

### Updating Flake Inputs
```bash
cd /etc/nixos
nix flake update
```

### Setting Up a New YubiKey

Historical local PAM provisioning only; not instructions for corporate keys.
Corporate access provisioning follows the corporate process.

To provision a new YubiKey with PIV authentication:

```bash
# List available YubiKeys
ykman list

# Run setup script with the serial number
~/setup-yubikey-piv.sh <serial-number>
```

The script will:
1. Change the default PIN (from 123456)
2. Change the default PUK (from 12345678)
3. Generate and protect a new management key
4. Create a self-signed certificate in slot 9E for authentication

### Checking YubiKey Status

```bash
# Check PIV configuration for a specific YubiKey
ykman --device <serial> piv info

# List all connected YubiKeys
ykman list

# View authorized certificates
cat ~/.eid/authorized_certificates
```

### Historical Local YubiKey Certificate Lifecycle

These records concern the retired local PAM setup, not corporate credentials.

**Current certificate expiry dates**:
- Nano (33890039): 2035-10-18 (10 years) ✓
- NFC (30635716): 2035-10-18 (10 years) ✓

**To renew a certificate** (automatically updates authorized_certificates):
```bash
~/renew-yubikey-cert.sh <serial-number> [validity-days]
# Default validity is 3650 days (10 years)
```

**Certificate validation**:
- pam_p11 checks certificates in `~/.eid/authorized_certificates`
- No CN-to-username mapping (uses full certificate matching)
- Certificates must not be expired
- Both certificates use `CN=rickard` for consistency

### pam_p11 vs pam_pkcs11

**Former local setup**: pam_p11 (lightweight, simple). Local authentication now
uses passwords; neither module is configured for YubiKey login in the Framework config.

**Why pam_p11?**
- Single user setup
- Self-signed certificates
- Simple authorized_certificates approach
- Less configuration overhead

**When to consider pam_pkcs11**:
- Multiple users
- Proper Certificate Authority (CA) setup
- Need CRL/OCSP revocation checking
- LDAP/Active Directory integration

## Notes for AI Assistants

- The working directory in `/etc/nixos` is symlinked to this repository
- Always check which machine configuration you're modifying (framework vs nuc)
- **Primary window manager is Niri** - most user configs will be in `~/.config/niri/`
- Power management is handled by auto-cpufreq, not power-profiles-daemon
- YubiKeys/PINs are for corporate access. Preserve password-based local login,
  screen unlock, and sudo; do not restore the retired YubiKey PAM setup.
- The system uses systemd-boot, not GRUB
