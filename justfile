set dotenv-load := false

# tack comes from the dev shell (pinned in .tack/pins.toml), entered unless
# already in it
dev := if env("IN_NIX_SHELL", "") == "" { "nix develop --command " } else { "" }
tack := dev + "tack"

# List available recipes
default:
    @just --list

# Build the default package (ConstructCraft and ccad)
build:
    nix build

# Run the ConstructCraft app from the flake
run *args:
    nix run . -- {{ args }}

# Check flake outputs and evaluation
check:
    nix flake check

# Format Nix and other configured files
fmt:
    nix fmt

# Check formatting without modifying files (the flake's treefmt check, run on a copy)
fmt-check:
    nix build --no-link ".#checks.$(nix eval --impure --raw --expr builtins.currentSystem).treefmt"

# Show the flake's outputs
show:
    nix flake show

# Update every tack pin (nixpkgs, devfmt, ConstructCraft and tack)
update:
    {{ tack }} update

# Update specific pins, e.g. `just update-input constructcraft`
update-input +inputs:
    {{ tack }} update {{ inputs }}

# Show which pins have newer upstream revisions or tags
look:
    {{ tack }} look

# Run any other tack command
tack *args:
    {{ tack }} {{ args }}

# Check formatting and the flake
verify: fmt-check check

# Remove build result symlinks
clean:
    rm -f result result-*

# Run ccad, ConstructCraft's command line
ccad *args:
    nix shell . --command ccad {{ args }}
