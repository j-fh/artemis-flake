{
  lib,
  buildDotnetModule,
  fetchFromGitHub,
  dotnetCorePackages,
  makeDesktopItem,
  copyDesktopItems,
  autoPatchelfHook,
  # Runtime libraries (Avalonia / SkiaSharp / HidSharp)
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

  # StrawberryShake's GraphQL code generator targets net9; without roll-forward
  # it finds no matching runtime next to the .NET 10 SDK during the build.
  env.DOTNET_ROLL_FORWARD = "Major";

  executables = [ "Artemis.UI.Linux" ];

  postPatch = ''
    # Artemis treats builds with version 1.0.0 as "local": that turns off the
    # built-in updater (which would write into the read-only Nix store) and the
    # version check for workshop plugins. buildDotnetModule sets
    # InformationalVersion to the Nix version, so force "local" here.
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

  # xdg-open is used to open links and folders.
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

  # The wrapper in bin/ is only created during the fixup phase.
  postFixup = ''
    ln -s $out/bin/Artemis.UI.Linux $out/bin/artemis
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "artemis";
      desktopName = "Artemis";
      genericName = "RGB Lighting";
      comment = "Profile-based RGB lighting control for peripherals";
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
    # Source-available, but for noncommercial use only: "unfree" to Nix.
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
      binaryNativeCode # native libraries from NuGet packages (SkiaSharp, HarfBuzz)
    ];
  };
}
