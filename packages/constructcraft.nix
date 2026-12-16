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
  src,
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
in
rustPlatform.buildRustPackage {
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
