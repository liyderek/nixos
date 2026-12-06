{ inputs, ... }: {
  flake.modules.homeManager.apps =
    { lib, pkgs, ... }:
    let
      # The stable nixpkgs pin has an older Vencord incompatible with current Discord.
      vencord =
        (import inputs.nixpkgs-master {
          inherit (pkgs.stdenv.hostPlatform) system;
          inherit (pkgs) config;
        }).vencord;
      discordWithVencord = pkgs.discord.override {
        withVencord = true;
        inherit vencord;
      };
      # Discord 1.0.171 empties the native require search path before loading
      # discord_desktop_core. Point it at the modules already in the package.
      patchedUnwrapped = (discordWithVencord.override { useFHSEnv = false; }).overrideAttrs (old: {
        postInstall = (old.postInstall or "") + ''
          ${pkgs.asar}/bin/asar extract "$out/opt/Discord/resources/_app.asar" "$TMPDIR/discord-asar"
          substituteInPlace "$TMPDIR/discord-asar/bundle.js" --replace-fail 'nativeModule.paths=[]' 'nativeModule.paths=[require("path").join(__dirname,"..","..","modules")]'
          ${pkgs.asar}/bin/asar pack "$TMPDIR/discord-asar" "$TMPDIR/patched.asar"
          mv "$TMPDIR/patched.asar" "$out/opt/Discord/resources/_app.asar"
          # core.asar resolves discord_utils as a bare package too, but the
          # native modules are siblings, not in node_modules.
          ${pkgs.asar}/bin/asar extract "$out/opt/Discord/modules/discord_desktop_core/core.asar" "$TMPDIR/core-asar"
          substituteInPlace "$TMPDIR/core-asar/bundle.js" --replace-fail 'require("discord_utils")' 'require(require("path").join(process.resourcesPath,"..","modules","discord_utils"))'
          # The renderer preload has its own Node loader. Its update IPC path
          # is not a node_modules tree, so retain the packaged module root.
          substituteInPlace "$TMPDIR/core-asar/mainScreenPreload.js" \
            --replace-fail 'nativeModule.paths=[]' 'nativeModule.paths=[require("path").join(process.resourcesPath,"..","modules")]' \
            --replace-fail 'nativeModule.paths=paths' 'nativeModule.paths=paths.concat(require("path").join(process.resourcesPath,"..","modules"))'
          ${pkgs.asar}/bin/asar pack "$TMPDIR/core-asar" "$TMPDIR/patched-core.asar"
          mv "$TMPDIR/patched-core.asar" "$out/opt/Discord/modules/discord_desktop_core/core.asar"
        '';
      });
    in
    {
      home.packages =
        with pkgs;
        lib.optionals (lib.meta.availableOn stdenv.hostPlatform discord) [
          # discord
          (discordWithVencord.override { unwrappedDiscord = patchedUnwrapped; })
        ];
    };
}
