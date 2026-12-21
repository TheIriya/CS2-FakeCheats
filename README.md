# FakeCheats

A [CounterStrikeSharp](https://github.com/roflmuffin/counterstrikesharp) plugin for CS2 community servers. The server defaults to
`sv_cheats=0`. The fake cheats switch controls the client-side `sv_cheats` value
for all players. Root noclip remains available independently of this switch.

Requires **[CounterStrikeSharp](https://github.com/roflmuffin/counterstrikesharp) 1.0.379+ with a compatible API
and .NET 10 runtime**. The same managed DLL supports Windows and Linux servers.

## Installation

1. Extract `FakeCheats.zip` and merge its `addons` directory into
   your server's `game/csgo/` directory.
2. Restart the server and check `css_plugins list`.
3. On first load, the plugin creates the main configuration and `messages.json`
   under `addons/counterstrikesharp/configs/plugins/FakeCheats/`.

The installation ZIP contains only the `addons` directory; the README is
available in the source repository. The package includes example JSON files. Existing configuration and message
files are preserved. No `cfg` directory or `server.cfg` is created or modified.

### Upgrading from FakeCheatsWhitelist

Stop the server and remove the old
`addons/counterstrikesharp/plugins/FakeCheatsWhitelist/` plugin directory before
installing FakeCheats. Do not load both names at the same time.

To preserve your settings and translations, rename the existing configuration
directory from `configs/plugins/FakeCheatsWhitelist/` to
`configs/plugins/FakeCheats/` and rename its main file from
`FakeCheatsWhitelist.json` to `FakeCheats.json`. Keep `messages.json` as it is.
All paths are relative to `addons/counterstrikesharp/`. If you do not migrate
the configuration, FakeCheats creates fresh defaults on its first load.

## Enable or disable fake cheats

Use the server console or RCON at any time:

```text
fakecheats_enabled 0
fakecheats_enabled 1
```

`0` disables fake cheats and `1` enables them. The default is `1`. Enter
`fakecheats_enabled` without arguments to query its current value. Other values
are rejected.

If you want a persistent setting, add your preferred line to your existing
`game/csgo/cfg/server.cfg` yourself:

```cfg
fakecheats_enabled 1
```

This is a **command-backed setting**, avoiding native custom ConVar creation
that failed on some servers in version 1.0.3. The console and `server.cfg` syntax
is the same. It is not an engine ConVar and is not available through ConVar-only
lookup or modification commands such as `incrementvar`.

Players with `@css/root` can also use `css_fc_enabled 0` or `css_fc_enabled 1`
from their game console without an RCON password. Both names control the same
global setting. Regular players cannot change it.

Changing the setting immediately synchronizes connected players. Connection,
spawn, round-start, and periodic synchronization use the latest fake cheats
setting for every player. Root noclip remains available when the switch is off.
A command received before the world is ready is applied when world initialization
completes. Plugin reload resets the switch to its default. The next execution of
`server.cfg` applies your configured value.

## Enable or disable real server cheats

Use the server console, RCON, or the game console with `@css/root`:

```text
css_fc_realcheats 1
css_fc_realcheats 0
```

`1` enables the engine's `sv_cheats` and `0` disables it. Run
`css_fc_realcheats` without arguments to query the real value. The setting
persists across map changes and resets to `0` on plugin load and unload.
Use this command to change it. The plugin corrects direct changes to the ConVar
on the next world update, after the engine's change callback returns.

Root can use engine-gated server commands such as `god` and `give` when real
cheats are enabled, subject to each command's engine checks. Real `sv_cheats`
affects the entire server, including server commands allowed by your whitelist
and engine behavior affecting other players. The plugin still applies its
server-command whitelist to regular players and sends their client-side value
according to the fake cheats switch.

## Player commands

With fake cheats enabled, enter supported commands in the **client console**:

```text
mat_fullbright 1
r_csgo_postprocess_enable 0
thirdperson
firstperson
incrementvar mat_fullbright 0 1 1
invprev
```

Use these directly, without a `cmd` prefix. Availability depends on the current
CS2 build: the plugin cannot restore removed commands or remove client-side
development restrictions. `invprev` normally does not require cheats.

| Command | Access | Purpose |
| --- | --- | --- |
| `css_fc_status` | Everyone / server | Show the switch, real server value, synchronization state, and access level |
| `css_fc_sync` | Everyone / server | Resend the current value to yourself, or to everyone when run by the server |
| `css_fc_enabled [0/1]` | Root / server | Query or change the global visual switch |
| `css_fc_realcheats [0/1]` | Root / server | Query or change the real server `sv_cheats` |
| `css_fc_noclip` | In-game root | Toggle your own noclip while alive |
| `css_fc_exec <command and arguments>` | In-game root | Dispatch one server command in your own player context |

No join message is sent. The old `ShowConnectMessage` option is ignored.

## Root noclip

Enter **`noclip`** directly in your client console, or retain your existing
`bind "v" "noclip"` binding. Run it again to disable noclip. You must be alive
and have `@css/root`. Regular players are denied, even if `noclip` is accidentally
added to `AdditionalAllowedServerCommands`.

Since version 1.0.5, the plugin removes the native `noclip` command's
`FCVAR_CHEAT` flag after installing the permission gate. This lets requests reach
the plugin when real `sv_cheats=0`. The native name and existing bindings call
the plugin's movement toggle for root players. The plugin restores the flag
before it removes the command hooks on unload.

`css_fc_noclip` and `css_fc_exec noclip` remain available as alternate entrances.
`css_fc_noclip` works for root even when fake cheats are disabled.
Client-side checks may block native `noclip` when fake cheats are disabled.
Use `css_fc_noclip` or bind it as shown below.
The plugin sets both player movement fields and sends a network state update,
without enabling real server cheats. It restores its changes on death, respawn,
root permission removal, map change, or plugin unload.

For example, bind a key in your client console:

```text
bind "v" "css_fc_noclip"
```

Native access uses `VEngineCvar007` and the ICvar layout from the s2sdk revision
pinned by [CounterStrikeSharp](https://github.com/roflmuffin/counterstrikesharp) 1.0.379. Future engine ABI changes may require an
update. Startup logs report whether native access was enabled; if lookup fails,
the alternate plugin commands remain available. Live engine behavior requires a
CS2 server to verify.

Other `css_fc_exec` requests still depend on the engine
and the target command's own checks. This dispatcher accepts one command, with
no semicolons, line breaks, or self-recursion. It does not execute local visual
commands or assign server ConVars.

To grant root access, add `@css/root` to the administrator's existing entry in
`addons/counterstrikesharp/configs/admins.json`, then run `css_admins_reload`:

```json
{
  "Server owner": {
    "identity": "REPLACE_WITH_YOUR_STEAMID64",
    "flags": ["@css/root"],
    "immunity": 100
  }
}
```

Merge this into your existing file. CSS's `@css/*` permission also grants root
access according to its permission rules.

## Language configuration

Edit the main file:

```text
addons/counterstrikesharp/configs/plugins/FakeCheats/FakeCheats.json
```

```json
{
  "ConfigVersion": 1,
  "Language": "en",
  "ReplicateIntervalSeconds": 3,
  "AdditionalAllowedServerCommands": []
}
```

Set `Language` to **`en`** for English or **`zhcn`** for Simplified Chinese.
English is the default, including when upgrading an existing configuration
without a `Language` property. This is one server-wide language selection.

Edit messages in the adjacent UTF-8 file:

```text
addons/counterstrikesharp/configs/plugins/FakeCheats/messages.json
```

Every entry contains both languages, for example:

```json
{
  "noclip_enabled": {
    "en": "[FakeCheats] Noclip enabled.",
    "zhcn": "[FakeCheats] 穿墙已开启。"
  },
  "switch_status": {
    "en": "[FakeCheats] fakecheats_enabled={0}; 0=off, 1=on.",
    "zhcn": "[FakeCheats] fakecheats_enabled={0}；0=关闭，1=开启。"
  }
}
```

The complete default catalog is generated automatically. The packaged
`messages.example.json` is a reference; edit `messages.json` for customization.
Command replies, command help, and normal plugin log messages use this catalog.
Source comments and the README are in English. Chinese text is kept in the
translation data.

Keep numbered placeholders such as `{0}` and `{1}` when translating messages.
They can be reordered. Write `{{` or `}}` for literal braces. Missing entries or
invalid custom formats use the built-in translation for the selected language.
If the entire file cannot be read or parsed, the plugin logs a warning and uses
its built-in catalog. Other language codes are rejected in the main config.

Reload the plugin or restart the server after editing either JSON file. Existing
custom messages are never overwritten during loading or installation.

## Official server command whitelist

Only known official CS2 command and ConVar names are subject to the whitelist.
By default, regular players cannot dispatch restricted official names such as
`noclip`, `god`, `give`, `ent_fire`, and `ent_create`. Root bypasses this plugin's
gate. Server console and RCON retain their administrative command access.

Common chat, buying, dropping, team, voting, spectator, and radio commands are
allowed. Movement and shooting use player input data and are unaffected. See
`src/CommandPolicy.cs` for the complete built-in command list.

Third-party commands pass through automatically, including commands without a
`css_` prefix. They do not need entries in `AdditionalAllowedServerCommands`.
Their owning plugins remain responsible for permission checks. FakeCheats'
own administrative command handlers also retain their root permission checks.

`src/official-commands.txt` contains the embedded official-name catalog and its
pinned GameTracking-CS2 source revision. It is loaded locally; the server does
not download command lists. Names absent from this snapshot pass through, so
the catalog needs updating when CS2 adds new official commands. A plugin using
the exact same name as an official command is subject to that name's policy.

`AdditionalAllowedServerCommands` remains compatible with existing configs and
can allow extra official names by exact name, for example:

```json
"AdditionalAllowedServerCommands": ["mp_restartgame"]
```

Wildcards such as `*` or `css_*` are rejected. Native `noclip` and direct
`sv_cheats` dispatch require root even if listed here. Denial messages are limited
to once every two seconds per player. `ReplicateIntervalSeconds` must be between
1 and 60.

## Client-side limitations

CSS cannot intercept or strictly whitelist commands executed locally on a
player's client. Spoofing `sv_cheats=1` may enable other local visual commands,
including other targets of local `incrementvar`. This plugin does not claim to
restrict client-local commands to the six listed above.

Explicitly forwarding `mat_fullbright`, `r_csgo_postprocess_enable`, or
`incrementvar` to the server is denied for regular players to prevent changes
to server-wide variables. Disabling fake cheats sends `sv_cheats=0` to all
players. Restoration of local visual and camera state depends on CS2. Engine
and third-party command checks still apply to root.

The plugin waits for world initialization before reading players and invalidates
queued initialization tasks on map changes or unload. Unload sets the server
`sv_cheats` to `0`, sends `0` to connected players, and restores noclip changes
owned by this plugin.

## Build and validation

With .NET 10 SDK installed, run PowerShell from this project directory:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

The script runs command policy, lifecycle, and localization checks, compiles the
plugin, and creates `dist/FakeCheats-1.0.11.zip`. Initial dependency
restore requires network access. Source and configuration comments are English.

GitHub Actions uses the same script for pushes to `main` and pull requests
targeting `main`. Every push to `main` uploads the versioned installation ZIP as
an artifact and creates a GitHub Release when that version has not been released
yet. Increase the version in `src/FakeCheats.csproj` before the next release.
Numeric version tags remain supported and must match the project version.

There is no running CS2 server in the build environment. Compilation and local
checks do not verify live rendering, movement, collision, or network behavior.
After deployment, verify startup, both switches, root/non-root access,
noclip cleanup, language selection, reconnects, map changes, and hot reload.
