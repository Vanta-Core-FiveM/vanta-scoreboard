# vanta-scoreboard

Scoreboard for [Vanta Core](https://github.com/Vanta-Core-FiveM/vanta-core). Forked from qb-scoreboard.

- **Players:** how many are online out of the server's slots.
- **On duty:** police, EMS, mechanics and taxi on duty (`Config.Jobs`; a job counts by its name or type, so
  `leo` jobs count as police).
- **Activities:** each robbery shows *Available*, *In progress* or how many police it needs
  (`Config.IllegalActions`).
- **IDs and names:** a player list and IDs above the heads of people next to you, shown to everyone, admins or
  nobody (`Config.ShowIDs`, `Config.ShowNames`).
- `HOME` opens it (`Config.Toggle = false` to hold the key instead). Vanta UI, no external scripts or CDNs.

## Requirements

- [vanta-core](https://github.com/Vanta-Core-FiveM/vanta-core)
- Robbery resources that mark activities busy: vanta-bankrobbery (banks, Pacific, Paleto), vanta-jewelery,
  vanta-truckrobbery (read through its `IsMissionActive` export).

## Installation

Put this folder in your `resources` directory and add, after `vanta-core`:

```cfg
ensure vanta-scoreboard
```

It also answers to the `qb-scoreboard` name. Settings are in `config.lua` (`Config.ServerName` is the title).

### For other resources

Mark an activity busy from your **server** code (clients can't):

```lua
TriggerEvent('qb-scoreboard:server:SetActivityBusy', 'storerobbery', true)  -- and false when it resets
exports['vanta-scoreboard']:SetActivityBusy('storerobbery', true)
```

Each `true` needs its own `false` (two banks robbed at once stay busy until both reset). A mark that is never
cleared expires after `Config.BusyTimeout` minutes.

## Security

Everything shown comes from the server when the scoreboard opens: the counts, which activities are busy, and
the IDs and names this player may see. Anything a player may not see is never sent. Activities can only be
marked busy by server code: the event is a server-only event (not a net event) and also ignores anything
with a player as its source.

### Changes from qb-scoreboard

1. **Any player could mark any robbery busy or free:** `qb-scoreboard:server:SetActivityBusy` was a net event,
   so a cheater could show every robbery as "in progress" (or clear it) for everyone. It now only works from
   server code.
2. **Everyone learned who the admins were:** the scoreboard data sent every player's admin opt-in flag to every
   client, and IDs were drawn above opted-in admins' heads.
3. An unknown activity name (from anyone) threw an error on the server and on every client.
4. One bank resetting marked "bank robbery" free while another was still being robbed.
5. Only the `police` job counted as police (not `leo`-type jobs like sheriff), and `sv_maxclients` was read on
   the client, where it isn't available.
6. Removed the client-side busy list that the server broadcast to every player on each change.

## Testing

```sh
lua tools/test_server.lua
```

Runs the server code against fake natives (29 checks: counts per job, what players and admins see, cleaned
names, the rate limit, busy activities from server code only, two banks at once, expiry, the export and the
vanta-truckrobbery export).

## Credits

Based on qb-scoreboard by Kakarot and the QBCore Framework team; their history is kept in this repository's git log.

## License

GPL-3.0, like qb-scoreboard (see LICENSE).
