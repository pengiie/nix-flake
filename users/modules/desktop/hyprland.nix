{ inputs, config, lib, pkgs, ... }: {
  home.packages = with pkgs; [
    libva
    qt5.qtwayland
    qt6.qtwayland
    grim
    slurp
    wl-clipboard
    playerctl
    hyprpicker
    inputs.nixpkgs-24.legacyPackages.${system}.waypipe
  ] ++ lib.lists.optional config.user.desktop.enableWallpaper pkgs.swww;

  wayland.windowManager.hyprland = {
    enable = true;
    xwayland.enable = true;
    configType = "lua";

    settings = {
      monitor = map (monitor: let
        resolution = "${toString monitor.resolution.width}x${toString monitor.resolution.height}@${toString monitor.refreshRate}";
        position = "${toString monitor.position.x}x${toString monitor.position.y}";
      in "${monitor.name}, ${resolution}, ${position}, ${toString monitor.scale}"
      ) config.host.monitors;

      input = {
        touchpad = {
          natural_scroll = true;
          scroll_factor = 0.5;
        };
        accel_profile = "flat";
      };

      ecosystem = {
        no_update_news = true;
        no_donation_nag = true;
      };

      general = {
        "col.inactive_border" = "rgba(00000000)";
        "col.active_border" = "rgba(${lib.strings.removePrefix "#" config.theme.colors.primary}77)";
        border_size = 2;

        gaps_in = config.theme.spacing.margins.desktop;
        gaps_out = config.theme.spacing.margins.desktop;

        resize_on_border = true;
      };

      cursor = {
        inactive_timeout = 2.5;
        no_hardware_cursors = true;
      };

      decoration = {
        rounding = 8;
      };

      misc = {
        disable_hyprland_logo = true;
        disable_splash_rendering = true;
      };

      debug = {
        damage_tracking = 0;
      };

      exec = ([
        "fc-cache -f; eww kill; eww daemon; ${lib.concatMapStringsSep " & " (m: "eww open ${m.name}-status-bar") config.host.monitors}"
      ] ++ (if config.user.desktop.enableWallpaper then [
        "pkill swww-daemon; swww-daemon &"
      ] else [
        "pkill swww-daemon"
      ]));

      env = lib.optionals config.host.nvidia [
        "LIBVA_DRIVER_NAME,nvidia"
        "XDG_SESSION_TYPE,wayland"
        "GBM_BACKEND,nvidia-drm"
        "__GLX_VENDOR_LIBRARY_NAME,nvidia"
      ];

      layerrule = [
        {
          "match:namespace" = "^(rofi)$";
          no_anim = true;
        }
      ];
    };

    extraConfig = ''
      local mod = "SUPER"

      -- Hyprland
      hl.bind(mod .. " + R", hl.dsp.exec_cmd("hyprctl reload"))
      hl.bind(mod .. " + Q", hl.dsp.window.close())
      hl.bind("ALT + F5", hl.dsp.window.close())
      hl.bind(mod .. " + SHIFT + ALT + Escape", hl.dsp.exit())

      -- Window Management
      hl.bind(mod .. " + H", hl.dsp.window.focus({ direction = "l" }))
      hl.bind(mod .. " + J", hl.dsp.window.focus({ direction = "d" }))
      hl.bind(mod .. " + K", hl.dsp.window.focus({ direction = "u" }))
      hl.bind(mod .. " + L", hl.dsp.window.focus({ direction = "r" }))
      hl.bind(mod .. " + SHIFT + H", hl.dsp.window.move({ direction = "l" }))
      hl.bind(mod .. " + SHIFT + J", hl.dsp.window.move({ direction = "d" }))
      hl.bind(mod .. " + SHIFT + K", hl.dsp.window.move({ direction = "u" }))
      hl.bind(mod .. " + SHIFT + L", hl.dsp.window.move({ direction = "r" }))
      hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
      hl.bind(mod .. " + Minus", hl.dsp.window.float({ action = "toggle" }))

      -- Workspaces 1–9
      for i = 1, 9 do
        hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = tostring(i) }))
        hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = tostring(i), silent = true }))
      end

      -- Monitors
      hl.bind(mod .. " + W", hl.dsp.workspace.swap_active("${config.host.desktop.quickSwap.left}", "${config.host.desktop.quickSwap.right}"))
      hl.bind(mod .. " + Left", hl.dsp.monitor.focus("${config.host.desktop.quickSwap.left}"))
      hl.bind(mod .. " + Right", hl.dsp.monitor.focus("${config.host.desktop.quickSwap.right}"))

      -- System Media & Audio
      hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pamixer -i 2"), { locked = true, repeating = true })
      hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pamixer -d 2"), { locked = true, repeating = true })
      hl.bind("XF86AudioMute", hl.dsp.exec_cmd("amixer sset 'Master' toggle"), { locked = true })
      hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
      hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
      hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

      -- Modes
      hl.bind(mod .. " + M", hl.dsp.exec_cmd("minimal-mode toggle"))

      -- Quick Apps
      hl.bind(mod .. " + T", hl.dsp.exec_cmd("kitty"))
      hl.bind(mod .. " + V", hl.dsp.exec_cmd("pavucontrol"))
      hl.bind(mod .. " + B", hl.dsp.exec_cmd("blueman"))
      hl.bind("ALT + Space", hl.dsp.exec_cmd("rofi -show drun"))
      hl.bind("Print", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | wl-copy]]))

      -- Mouse Binds
      hl.bind(mod .. " + SHIFT + mouse:272", hl.dsp.window.move(), { mouse = true })

      -- Window Rules
      hl.window_rule({
        match            = { class = "^(showmethekey-gtk)$" },
        no_initial_focus = true,
        no_focus         = true,
        float            = true,
        pin              = true,
        opacity          = "0.0 override 0.0 override",
        decorate         = false,
      })

      hl.window_rule({
        match = { class = "^(pavucontrol)$" },
        float = true,
      })

      hl.window_rule({
        match = { class = "^(blueman)$" },
        float = true,
      })

      hl.window_rule({
        match   = { class = "^(ninjabrainbot-Main)$" },
        float   = false,
        opacity = "0.5",
      })

      hl.window_rule({
        match       = { float = true },
        border_size = 0,
      })
    '' + lib.optionalString config.host.laptop ''
      -- Laptop Brightness
      hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("light -A 5%"), { locked = true, repeating = true })
      hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("light -U 5%"), { locked = true, repeating = true })
    '';
  };
}