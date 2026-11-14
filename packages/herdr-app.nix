{ lib, stdenv, fetchurl, autoPatchelfHook, makeWrapper, makeDesktopItem,
  copyDesktopItems, libxcb, libxkbcommon, wayland, vulkan-loader,
  libGL, fontconfig, callPackage }:

let
  core = callPackage ./herdr-core.nix { };
  runtimeLibs = [ wayland vulkan-loader libxkbcommon libGL fontconfig ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "herdr-app";
  version = "0.1.15";

  # Pinned from https://releases.herdr.dev/app/latest.json.
  src = fetchurl {
    url = "https://releases.herdr.dev/app/${finalAttrs.version}/herdr-app-linux-x86_64.tar.gz";
    sha256 = "f99e1e04be82c0e10b2f69ee7403ca34386f480d92511df5865af4703e7655dd";
  };

  nativeBuildInputs = [ autoPatchelfHook makeWrapper copyDesktopItems ];
  buildInputs = [ libxcb libxkbcommon stdenv.cc.cc.lib ];
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  desktopItems = [ (makeDesktopItem {
    name = "herdr-app";
    desktopName = "Herdr";
    comment = "Terminals and coding agents that keep running";
    exec = "herdr-app";
    icon = "herdr-app";
    categories = [ "Development" ];
    startupWMClass = "herdr-app";
  }) ];

  installPhase = ''
    runHook preInstall
    install -Dm755 herdr-app "$out/bin/herdr-app"
    install -Dm644 herdr-app.svg "$out/share/icons/hicolor/scalable/apps/herdr-app.svg"
    install -Dm644 LICENSE "$out/share/licenses/herdr-app/LICENSE"
    install -Dm644 THIRD-PARTY-NOTICES "$out/share/licenses/herdr-app/THIRD-PARTY-NOTICES"
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram "$out/bin/herdr-app" \
      --prefix PATH : ${lib.makeBinPath [ core ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
  '';

  meta = {
    description = "Herdr desktop client for persistent coding agents";
    homepage = "https://herdr.dev/";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "herdr-app";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
