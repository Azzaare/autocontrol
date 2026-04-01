**Original Author:** Ricky Gall
**Contributors:** Azzaare
**Version:** 2.0.5

## What AutoControl Does
`AutoControl` is a Windower addon for Puppetmaster that makes automaton attachment management easier.

It provides:
- named attachment sets stored in `autocontrol/data/settings.xml`
- a generic bootstrap template in `autocontrol/data/template_settings.xml`
- attachment swapping with optional deactivate/reactivate flow
- maneuver timers
- burden tracker display
- optional built-in String Theory preset library

It only works on `PUP` main job.

## Core Commands
- `//acon help`
- `//acon setlist`
  Lists user-defined sets and, if enabled, built-in String Theory sets and aliases.
- `//acon saveset <setname>`
  Saves your current automaton head/frame/attachments as a user set.
- `//acon equipset <setname>`
  Equips the requested set and then follows normal AutoActivate / AutoDeusExAutomata behavior.
- `//acon equip_noactivate <setname>`
  Equips the requested set without auto-activating afterward. Useful for partial or prep-only sets such as `st_skillups`.
- `//acon attlist <setname>`
  Prints the resolved contents of a set.
- `//acon list`
  Prints the currently equipped automaton setup.

## String Theory Presets
AutoControl now includes an optional built-in preset library derived from the String Theory PUP guide.

This includes:
- major automaton attachment families
- JP-aware aliases for `0jp`, `100jp`, and `1200jp`
- several descriptive variants for tank, DD, mage, and overdrive families

Examples:
- `//acon equipset st_turtle_tank`
- `//acon equipset st_overdrive`
- `//acon equipset st_overdrive_mdt`
- `//acon equip_noactivate st_skillups`

### Family Discovery
- `//acon families`
  Lists family keywords grouped by role.
- `//acon families tank`
  Filters families by group.
- `//acon variants <family>`
  Lists aliases and explicit variants for a family.
- `//acon familyhelp <family>`
  Shows purpose, common maneuvers, and suggested variants.

Examples:
- `//acon families`
- `//acon variants od`
- `//acon familyhelp blm`

### Built-in String Theory Toggle
You can disable all built-in String Theory preset features in `autocontrol/data/settings.xml`:

```xml
<EnableStringTheorySets>true</EnableStringTheorySets>
```

If set to `false`:
- built-in `st_...` presets are not loaded
- `families`, `variants`, and `familyhelp` will report that String Theory support is disabled
- your own saved sets in `settings.xml` still work normally

## Template vs Personal Settings
AutoControl now supports a split between:
- `autocontrol/data/template_settings.xml`
  A generic template meant to be shared in a repository.
- `autocontrol/data/settings.xml`
  The real per-player settings file.

On load:
- if `settings.xml` exists, AutoControl uses it normally
- if `settings.xml` is missing and `template_settings.xml` exists, AutoControl copies the template and uses that as the new personal settings file

This is intended to make addon updates safer for teams or shared repositories.

Recommended Git behavior:
- keep `template_settings.xml` tracked
- ignore `settings.xml`

The addon includes:
- `autocontrol/.gitignore`

with:

```text
data/settings.xml
```

If your repository was already tracking `settings.xml`, you still need to untrack it once on the Git side for the ignore rule to fully take effect.

## Activation Behavior
AutoControl supports two optional post-swap actions:

- `<AutoActivate>true</AutoActivate>`
  Uses `Activate` after equipping attachments if possible.
- `<AutoDeusExAutomata>true</AutoDeusExAutomata>`
  Uses `Deus Ex Automata` if `Activate` is unavailable and this option is enabled.

If you want to prepare a set without summoning the automaton, use:
- `//acon equip_noactivate <setname>`

## Burden Tracker
The burden tracker and maneuver timers remain independent of the String Theory preset system.

Tracker-related commands:
- `//acon maneuvertimers`
- `//acon mt`
- `//acon fonttype <name>`
- `//acon fontsize <size>`
- `//acon pos <x> <y>`
- `//acon bgcolor <r> <g> <b>`
- `//acon txtcolor <r> <g> <b>`
- `//acon settings`
- `//acon show`
- `//acon hide`

## Optional GearSwap Integration
AutoControl has an optional integration path with the PUP GearSwap package in `GearSwap/data/PUP-LIB`.

When both addons are loaded:
- AutoControl sends a lightweight IPC hint after built-in String Theory sets are equipped
- the PUP GearSwap can update `PetModeCycle` / `PetStyleCycle` to stay coherent with the selected attachment family

Important:
- AutoControl does not require GearSwap
- GearSwap does not require AutoControl
- if one addon is missing, the other continues to work normally

This means:
- with only AutoControl loaded, attachment management still works
- with only GearSwap loaded, normal PUP gear logic still works
- when both are loaded, they can cooperate without creating a hard dependency

## Notes
- User-defined sets in `settings.xml` always remain available.
- Built-in String Theory presets are read-only convenience presets; save your own custom variants if you want permanent personal names.
