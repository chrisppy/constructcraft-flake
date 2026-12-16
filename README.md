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
