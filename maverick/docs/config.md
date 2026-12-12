# Config

## Where it lives

- `config/config.txt` pulls in `config/maverick/maverick_config.txt` with `$include` (a one-line MAVERICK EDIT, after the Skyrat and Bubber includes).
- `config/maverick/maverick_config.txt` holds every Maverick switch, each with a `##` note above it.
- `config/maverick/privacy_policy.txt` is the policy text the age gate shows.
- The entries (the code side) are in `modular_~maverick/code/controllers/configuration/entries/maverick_config_entries.dm`, or next to the feature that uses them: `entries/amas.dm`, `modules/age_gate/config.dm`, `modules/jobs/blacksmith_job.dm`, `modules/automapper/automapper_disable.dm`.
- Skyrat and Bubber have their own files: `config/skyrat/skyrat_config.txt`, `config/bubbers/`.

## Add a toggle

1. Define the entry. Start the name with `maverick_`, write a doc comment, and give it the default you want in tests (see "CI does not read this file" below).

   ```dm
   /// Turns the example feature on
   /datum/config_entry/flag/maverick_example
   	default = TRUE
   ```

   Put it in the feature's own file when the feature has one. Every feature that appends to `maverick_config_entries.dm` conflicts with every other one at the end of the file when the playtest branch merges them.

2. Add the line to `config/maverick/maverick_config.txt` with a short note:

   ```
   ## Turns the example feature on.
   MAVERICK_EXAMPLE
   ```

3. Read it in code: `if(!CONFIG_GET(flag/maverick_example)) return`.

The key in the text file is the entry's type name, matched without regard to case (the loader lowercases it).

## Entry types

| Type | In the text file | `CONFIG_GET` returns |
|------|------------------|----------------------|
| `flag` | the name alone (or `NAME 1`) turns it on; `#` in front or `NAME 0` turns it off | TRUE or FALSE |
| `number` | `NAME 10` | a number. Set `integer`, `min_val`, `max_val` on the entry to clamp it. |
| `string` | `NAME some text` | text |
| `str_list` | one line per item, `NAME item` (repeat the line) | a list of text |
| `number_list` | `NAME 1 2 3` on one line | a list of numbers |
| `keyed_list` | one line per key, `NAME key` (repeat the line) | an associative list. Set `key_mode` and `value_mode`; `VALUE_MODE_FLAG` makes each key TRUE. |

Real examples: `MAVERICK_SPECIES_DISABLED` and `MAVERICK_AUTOMAPPER_DISABLED` are keyed lists, `MAVERICK_FINE_EVASION_MINUTES` is a number where 0 turns the feature off.

The definitions of these types are in `code/controllers/configuration/config_entry.dm`.

## CI does not read this file

Unit tests and CI start the server with `tools/ci/ci_config.txt` as the whole config. It has no `$include`, so `maverick_config.txt` is never read there. Every Maverick entry runs at its code `default`. A flag with no `default` is off.

So set the code `default` to the value you ship in `maverick_config.txt`, unless you want tests to run with the feature off. `maverick_local_debug` is off in code and on in the file on purpose: it is for local servers only.

## Changing values live

Admins can edit an entry with View Variables on the config datum. Entries with `protection = CONFIG_ENTRY_LOCKED` refuse edits, and `CONFIG_ENTRY_HIDDEN` hides the value. Use both for anything secret.
