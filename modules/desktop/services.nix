_: {
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      xdg.portal = {
        enable = true;
        # Niri configures the GNOME portal for screencasting; Sway configures wlr.
        extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
        config.common.default = [ "gtk" ];
      };

      # Driverless provisioning queries the printer. An offline printer must
      # not fail cups.service and the entire system activation.
      systemd.services.brother-printer = {
        description = "Provision Brother printer when reachable";
        after = [ "cups.service" ];
        requires = [ "cups.service" ];
        path = [
          pkgs.cups
          pkgs.glibc.bin
        ];
        serviceConfig.Type = "oneshot";
        script = ''
          if getent hosts BRWDCE994421D9D.local >/dev/null; then
            if lpadmin -p Brother_HL_L8360CDW_series -E -m everywhere -v ipp://BRWDCE994421D9D.local:631/ipp/print; then
              lpadmin -d Brother_HL_L8360CDW_series || true
            fi
          fi
        '';
      };
      systemd.timers.brother-printer = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "2m";
          OnUnitInactiveSec = "10m";
        };
      };

      services = {
        # Enable the X11 windowing system.
        # You can disable this if you're only using the Wayland session.
        xserver = {
          enable = true;
          windowManager.i3.enable = true;
          # displayManager.gdm.enable = true;
        };

        # Enable the KDE Plasma Desktop Environment.
        # services.displayManager.sddm.enable = true;
        # desktopManager.plasma6.enable = true;

        xserver.xkb = {
          layout = "us";
          variant = "";
        };
        printing = {
          enable = true;
          browsing = true;
          browsedConf = ''
            BrowseDNSSDSubTypes _cups,_print
            BrowseLocalProtocols all
            BrowseRemoteProtocols all
            CreateIPPPrinterQueues All

            BrowseProtocols all
          '';
        };
        avahi = {
          enable = true;
          nssmdns4 = true;
          openFirewall = true;
        };
        pipewire = {
          enable = true;
          alsa.enable = true;
          alsa.support32Bit = pkgs.stdenv.hostPlatform.isx86_64;
          pulse.enable = true;
          wireplumber.enable = true;
          # If you want to use JACK applications, uncomment this
          #jack.enable = true;

          # use the example session manager (no others are packaged yet so this is enabled by default,
          # no need to redefine it in your config for now)
          #media-session.enable = true;
        };
        #
        # greetd = {
        #   enable = true;
        #   settings = rec {
        #     initial_session = {
        #       command = "${pkgs.sway}/bin/sway";
        #       user = "derek";
        #     };
        #     default_session = initial_session;
        #   };
        # };

        greetd = {
          enable = true;
          settings = rec {
            # Auto-login derek into niri without password
            initial_session = {
              command = "${pkgs.niri}/bin/niri-session";
              user = "derek";
            };
            default_session = initial_session;
          };
        };
        system76-scheduler.enable = true;

        # vpn
        # mullvad-vpn.enable = true;
        # mullvad-vpn.package = pkgs.mullvad-vpn;

        # resolved = {
        # enable = true;
        # settings = {
        # Domains = ["~."];
        # FallbackDNS = [
        # "1.1.1.1#one.one.one.one"
        # "1.0.0.1#one.one.one.one"
        # ];
        # };
        # };

        avahi.publish.enable = true;
        avahi.publish.userServices = true;
        qemuGuest.enable = true;
        spice-vdagentd.enable = true;

        xserver.desktopManager.xfce.enable = true;
        xserver.desktopManager.xfce.noDesktop = true;

        # tailscale.enable = true;
        # tailscale.useRoutingFeatures = "server";

        udev.packages = [
          pkgs.platformio-core
          pkgs.openocd
        ];

        usbmuxd.enable = true;

        openssh = {
          enable = true;
          settings = {
            PasswordAuthentication = false;
            PermitRootLogin = "no";
          };
        };

        tailscale.enable = true;
      };

      # services.open-webui.enable = true;
    };
}
