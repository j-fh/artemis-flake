{
  lib,
  buildDotnetModule,
  fetchFromGitHub,
  dotnetCorePackages,
  makeDesktopItem,
  copyDesktopItems,
  autoPatchelfHook,
  # Laufzeitbibliotheken (Avalonia / SkiaSharp / HidSharp)
  stdenv,
  fontconfig,
  libGL,
  libICE,
  libSM,
  libX11,
  libXcursor,
  libXext,
  libXi,
  libXrandr,
  libxkbcommon,
  udev,
  libusb1,
  vulkan-loader,
  xdg-utils,
}:

buildDotnetModule {
  pname = "artemis";
  version = "0-unstable-2026-11-27";

  src = fetchFromGitHub {
    owner = "Artemis-RGB";
    repo = "Artemis";
    rev = "30eb23f302765cf643c886f7c95de9c15307f164";
    hash = "sha256-ACNsNWnlcIm+XrSRL/SQ8mk+nXxKtNZrlCLu9112FPo=";
  };

  projectFile = "src/Artemis.UI.Linux/Artemis.UI.Linux.csproj";
  nugetDeps = ./deps.json;

  dotnet-sdk = dotnetCorePackages.sdk_10_0;
  dotnet-runtime = dotnetCorePackages.runtime_10_0;

  # Der GraphQL-Codegenerator von StrawberryShake ist für net9 gebaut; ohne
  # Roll-Forward findet er im Build neben dem .NET-10-SDK keine passende Runtime.
  env.DOTNET_ROLL_FORWARD = "Major";

  executables = [ "Artemis.UI.Linux" ];

  postPatch = ''
    # Artemis behandelt Builds mit der Version 1.0.0 als "local": dann sind der
    # eingebaute Updater (der ins schreibgeschützte Nix-Store schreiben würde) und
    # die Versionsprüfung von Workshop-Plugins aus. buildDotnetModule setzt
    # InformationalVersion auf die Nix-Version, daher hier fest auf "local".
    substituteInPlace src/Artemis.Core/Constants.cs \
      --replace-fail '.InformationalVersion.StartsWith("1.0.0")' '.InformationalVersion.Length >= 0'
  '';

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    fontconfig
  ];

  runtimeDeps = [
    fontconfig
    libGL
    libICE
    libSM
    libX11
    libXcursor
    libXext
    libXi
    libXrandr
    libxkbcommon
    udev
    libusb1
    vulkan-loader
  ];

  # xdg-open wird zum Öffnen von Links und Ordnern benutzt.
  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [ xdg-utils ])
  ];

  postInstall = ''
    for size in 16 32 48 64 128 256; do
      install -Dm644 src/Artemis.UI.Linux/Icons/''${size}x''${size}/apps/artemis.png \
        $out/share/icons/hicolor/''${size}x''${size}/apps/artemis.png
    done
  '';

  # Der Wrapper unter bin/ entsteht erst in der Fixup-Phase.
  postFixup = ''
    ln -s $out/bin/Artemis.UI.Linux $out/bin/artemis
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "artemis";
      desktopName = "Artemis";
      genericName = "RGB-Beleuchtung";
      comment = "Profilbasierte RGB-Steuerung für Peripherie";
      exec = "artemis --route=%u";
      icon = "artemis";
      categories = [
        "Utility"
        "Settings"
      ];
      mimeTypes = [ "x-scheme-handler/artemis" ];
      startupWMClass = "Artemis.UI.Linux";
    })
  ];

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Unified RGB lighting control for your peripherals and games";
    homepage = "https://artemis-rgb.com";
    # Quelloffen, aber nur für nicht-kommerzielle Nutzung: für Nix "unfree".
    license = {
      shortName = "polyform-nc-100";
      fullName = "PolyForm Noncommercial License 1.0.0";
      spdxId = "PolyForm-Noncommercial-1.0.0";
      url = "https://polyformproject.org/licenses/noncommercial/1.0.0";
      free = false;
      redistributable = true;
    };
    mainProgram = "artemis";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [
      fromSource
      binaryNativeCode # native Libraries aus NuGet-Paketen (SkiaSharp, HarfBuzz)
    ];
  };
}
