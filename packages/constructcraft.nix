# ConstructCraft (the desktop app) and ccad (its command line and MCP server).
# `src` is the tack pin; the version and the crates come from its own
# Cargo.toml and Cargo.lock, so an update needs no hashes here.
{
  lib,
  rustPlatform,
  makeWrapper,
  pkg-config,
  desktop-file-utils,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  vulkan-loader,
  wayland,
  writeText,
  src,
  # Color tokens for ConstructCraft's dark palette (or its light one, with
  # `dark = false`): { accent = "#rrggbb"; ... }, by the field names of
  # `Palette` in crates/cc_app/src/theme.rs. twinight's
  # lib.base24.apps.constructcraft gives them from a theme. Unset fields keep
  # ConstructCraft's colors.
  palette ? null,
}:
let
  manifest = lib.importTOML "${src}/Cargo.toml";

  # Opened with dlopen by winit and wgpu, so they aren't in the RPATH.
  runtimeLibs = [
    libGL
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    vulkan-loader
    wayland
  ];

  # theme.rs with one palette's colors replaced. The palettes are consts, so
  # this is done on the source; a field it can't find (say, renamed
  # upstream) fails the evaluation instead of being skipped.
  themeFile = "crates/cc_app/src/theme.rs";
  recolored =
    let
      text = builtins.readFile "${src}/${themeFile}";
      const = if palette.dark or true then "DARK" else "LIGHT";
      start = "pub const ${const}: Palette = Palette {\n";
      halves = lib.splitString start text;
      rest = lib.splitString "\n};" (builtins.elemAt halves 1);
      body = lib.splitString "\n" (builtins.head rest);
      tokens = removeAttrs palette [ "dark" ];

      fieldOf = line: builtins.match "    ([a-z_]+): .*," line;
      rgb =
        color:
        let
          m = builtins.match "#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})" color;
        in
        if m == null then
          throw "constructcraft-flake: palette colors are \"#rrggbb\", not ${color}"
        else
          "Color32::from_rgb(${lib.concatMapStringsSep ", " (c: "0x${lib.toUpper c}") m})";
      recolor =
        line:
        let
          field = fieldOf line;
        in
        if field != null && tokens ? ${builtins.head field} then
          "    ${builtins.head field}: ${rgb tokens.${builtins.head field}},"
        else
          line;

      known = map builtins.head (lib.filter (f: f != null) (map fieldOf body));
      unknown = lib.subtractLists known (builtins.attrNames tokens);
    in
    if builtins.length halves != 2 then
      throw "constructcraft-flake: can't find the ${const} palette in ${themeFile}"
    else if unknown != [ ] then
      throw "constructcraft-flake: ConstructCraft's palette has no ${lib.concatStringsSep ", " unknown}"
    else
      writeText "theme.rs" (
        builtins.head halves
        + start
        + lib.concatStringsSep "\n" (map recolor body)
        + "\n};"
        + lib.concatStringsSep "\n};" (builtins.tail rest)
      );
in
rustPlatform.buildRustPackage (
  {
    pname = "constructcraft";
    inherit (manifest.workspace.package) version;
    inherit src;

    cargoLock.lockFile = "${src}/Cargo.lock";

    cargoBuildFlags = [
      "-p"
      "cc_app"
      "-p"
      "cc_cli"
    ];

    nativeBuildInputs = [
      desktop-file-utils
      makeWrapper
      pkg-config
    ];

    buildInputs = runtimeLibs;

    # Upstream's CI runs the tests; some need a GPU. The install check below
    # runs the built ccad instead.
    doCheck = false;

    # The same files as upstream's packaging/linux/install-tree.sh.
    postInstall = ''
      install -Dm644 packaging/linux/constructcraft.desktop -t $out/share/applications
      install -Dm644 packaging/linux/constructcraft.xml -t $out/share/mime/packages
      install -Dm644 assets/icons/app-icon-256.png \
        $out/share/icons/hicolor/256x256/apps/constructcraft.png
      install -Dm644 assets/icons/app-icon.png \
        $out/share/icons/hicolor/512x512/apps/constructcraft.png
      desktop-file-validate $out/share/applications/constructcraft.desktop
    '';

    # Nix updates the app, so its daily update check is off by default.
    postFixup = ''
      for bin in constructcraft ccad; do
        wrapProgram $out/bin/$bin \
          --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
          --set-default CONSTRUCTCAD_NO_UPDATE_CHECK 1
      done
    '';

    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      export HOME=$TMPDIR
      $out/bin/ccad --version | grep -F ${manifest.workspace.package.version}
      $out/bin/ccad commands | grep -F truss_create
      runHook postInstallCheck
    '';

    meta = {
      description = "Open source BIM authoring app, with a command line and MCP server";
      homepage = "https://constructcraft.net/";
      changelog = "https://github.com/francisreboucas/constructcraft/blob/v${manifest.workspace.package.version}/CHANGELOG.md";
      license = lib.licenses.gpl3Plus;
      mainProgram = "constructcraft";
      platforms = lib.platforms.linux;
    };
  }
  # Only with a palette, so the default package stays the same derivation
  # (and cached) as before.
  // lib.optionalAttrs (palette != null) {
    postPatch = ''
      cp ${recolored} ${themeFile}
    '';
  }
)
