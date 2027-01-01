# constructcraft-flake

A Nix flake for [ConstructCraft](https://constructcraft.net/), an open source
BIM authoring app, built from its source release. It isn't in nixpkgs.

The package has both programs:

- `constructcraft`: the desktop app
- `ccad`: its command line, script runner and MCP server

It builds for `x86_64-linux` and `aarch64-linux`.

## Running it

```
just run                    # the desktop app
just ccad commands          # any ccad command
```

The app's daily check for new releases is off, since Nix updates it
(`CONSTRUCTCAD_NO_UPDATE_CHECK=1` in the wrapper).

## Using it from another tack project

```toml
[inputs.constructcraft-flake]
follows = { devfmt = "devfmt", nixpkgs = "nixpkgs" }
url     = "github:chrisppy/constructcraft-flake"
```

Then install `constructcraft-flake.packages.${system}.default`.

## Colors

ConstructCraft builds its light and dark palettes in, so the package takes a
`palette` override that replaces one of them at build time: color tokens by the
field names of `Palette` in `crates/cc_app/src/theme.rs`, as `"#rrggbb"`, and
`dark = false` to replace the light palette instead of the dark one. Fields you
leave out keep ConstructCraft's colors, and a field it doesn't have fails the
evaluation. [twinight](https://github.com/red-oxide/twinight) gives them from a
base24 theme:

```nix
constructcraft-flake.packages.${system}.default.override {
  palette = twinight.lib.base24.apps.constructcraft twinight.lib.base24.themes.harbor;
}
```

Then pick that palette (Dark, or Light for a light theme) in ConstructCraft's
preferences.

## Updating

Inputs are pinned with [tack](https://github.com/manic-systems/tack) in `.tack/`
instead of flake inputs, so there is no `flake.lock`. ConstructCraft follows its
newest release tag, and its version and crates are read from its own
`Cargo.toml` and `Cargo.lock`, so there are no hashes to change by hand.

```
just look                          # what would move
just update                        # every pin
just update-input constructcraft   # only ConstructCraft
```

## License

The Nix code here is [MIT](LICENSE). ConstructCraft itself is GPL-3.0-or-later.
