_: {
  local.modules.notifications.system =
    {
      inputs,
      lib,
      config,
      pkgs,
      ...
    }:
    {
      age.secrets.gmail-password = {
        file = "${inputs.secrets}/server/gmail_password.age";
        owner = "root";
        group = "root";
        mode = "0400";
      };

      security.pam.services.sshd.rules.session.ssh-notify = {
        order = 12200;
        control = "optional";
        modulePath = "${pkgs.pam}/lib/security/pam_exec.so";
        args = [
          "${pkgs.writeShellScript "ssh-notify" ''
            ACTION="login"
            if [ "$PAM_TYPE" = "close_session" ]; then
              ACTION="logout"
            fi
            echo "$(${pkgs.coreutils}/bin/date -Iseconds)|$ACTION|$PAM_USER|$PAM_RHOST" >> /var/log/ssh-logins.log
          ''}"
          "quiet"
        ];
      };

      programs.msmtp = {
        enable = true;
        setSendmail = true;
        defaults = {
          auth = true;
          tls = true;
          tls_trust_file = "/etc/ssl/certs/ca-bundle.crt";
          logfile = "/var/log/msmtp.log";
        };
        accounts.gmail = {
          host = "smtp.gmail.com";
          port = 587;
          from = "nixoshomeservernc@gmail.com";
          user = "nixoshomeservernc@gmail.com";
          passwordeval = "cat ${config.age.secrets.gmail-password.path}";
        };
      };

      services = {
        smartd = {
          enable = true;
          notifications = {
            mail = {
              enable = true;
              sender = "nixoshomeservernc@gmail.com";
              recipient = "savoury.nathaniel@gmail.com";
              mailer = "${pkgs.msmtp}/bin/msmtp";
            };
          };
        };

        logrotate.settings.msmtp = {
          files = "/var/log/msmtp.log";
          frequency = "weekly";
          rotate = 4;
          compress = true;
        };

        zfs.zed = {
          enableMail = true;
          settings = {
            ZED_DEBUG_LOG = "/var/log/zed.debug.log";
            ZED_EMAIL_ADDR = [ "savoury.nathaniel@gmail.com" ];
            ZED_EMAIL_PROG = "${pkgs.msmtp}/bin/msmtp";
            ZED_EMAIL_OPTS = "-a gmail @ADDRESS@";

            # Email on these events:
            ZED_NOTIFY_VERBOSE = true;
            ZED_NOTIFY_DATA = true; # Data errors
            ZED_NOTIFY_IO_ERRORS = 10; # After 10 I/O errors
            ZED_NOTIFY_POOL_SCRUB = true; # Notify after scrubs
          };
        };
      };

      systemd = {
        tmpfiles.rules = [ "f /var/log/zed.debug.log 0644 root root -" ];

        paths.ssh-login-notify = {
          description = "Watch for SSH logins";
          wantedBy = [ "multi-user.target" ];
          pathConfig = {
            PathChanged = "/var/log/ssh-logins.log";
            Unit = "ssh-login-notify.service";
          };
        };

        timers = {
          disk-space-check = {
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = "daily";
              Persistent = true;
            };
          };

          container-health-check = {
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = "hourly";
              Persistent = true;
            };
          };
        };

        services = {
          zfs-zed = {
            path = with pkgs; [
              zfs
              coreutils
              util-linux
              gawk
              gnugrep
              gnused
            ];
          };

          disk-space-check = {
            serviceConfig.Type = "oneshot";
            script = ''
              USAGE=$(${pkgs.zfs}/bin/zfs get -H -o value used tank | ${pkgs.gnused}/bin/sed 's/%//')
              THRESHOLD=80
              if [ "$USAGE" -gt "$THRESHOLD" ]; then
                echo "Subject: Disk Space Warning on $(${pkgs.inetutils}/bin/hostname)

                ZFS pool 'tank' is at ''${USAGE}% capacity
                Current usage: $(${pkgs.zfs}/bin/zfs list tank -o used,avail)" | \
                ${pkgs.msmtp}/bin/msmtp -a gmail savoury.nathaniel@gmail.com
              fi
            '';
          };

          nixos-upgrade = {
            postStop = ''
              if [ "$SERVICE_RESULT" != "success" ]; then
                echo "Subject: NixOS Upgrade Failed on $(${pkgs.inetutils}/bin/hostname)

                NixOS automatic upgrade failed on $(date)
                Check logs with: journalctl -u nixos-upgrade" | \
                ${pkgs.msmtp}/bin/msmtp -a gmail savoury.nathaniel@gmail.com
              else
                echo "Subject: NixOS Upgrade Successful on $(${pkgs.inetutils}/bin/hostname)

                NixOS automatic upgrade completed successfully on $(date)" | \
                ${pkgs.msmtp}/bin/msmtp -a gmail savoury.nathaniel@gmail.com
              fi
            '';
          };

          "notify-email@" = {
            description = "Send email notification for %i";
            serviceConfig = {
              Type = "oneshot";
              Environment = "SERVICE=%i";
              ExecStart = pkgs.writeShellScript "notify-email" ''
                echo "Subject: Service Failed: $SERVICE on $(${pkgs.inetutils}/bin/hostname)

                Service $SERVICE has failed on $(date)
                Check status with: systemctl status $SERVICE
                Check logs with: journalctl -u $SERVICE" | \
                ${pkgs.msmtp}/bin/msmtp -a gmail savoury.nathaniel@gmail.com
              '';
            };
          };

          container-health-check = {
            serviceConfig.Type = "oneshot";
            script =
              let
                containerNames = lib.attrNames config.virtualisation.oci-containers.containers;
              in
              lib.optionalString (containerNames != [ ]) ''
                FAILED=""
                for container in ${lib.concatStringsSep " " containerNames}; do
                  if ! ${pkgs.podman}/bin/podman ps --format "{{.Names}}" | ${pkgs.gnugrep}/bin/grep -q "^$container$"; then
                    FAILED="$FAILED\n- $container"
                  fi
                done

                if [ -n "$FAILED" ]; then
                  echo -e "Subject: Container Health Alert on $(${pkgs.inetutils}/bin/hostname)

                  The following containers are not running:$FAILED

                  Check with: podman ps -a" | \
                  ${pkgs.msmtp}/bin/msmtp -a gmail savoury.nathaniel@gmail.com
                fi
              '';
          };

          ssh-login-notify = {
            description = "Send SSH login notification email";
            serviceConfig = {
              Type = "oneshot";
              ExecStart = pkgs.writeShellScript "send-ssh-notification" ''
                LAST_LOGIN=$(${pkgs.coreutils}/bin/tail -n 1 /var/log/ssh-logins.log)
                IFS='|' read -r TIMESTAMP ACTION USER HOST <<< "$LAST_LOGIN"

                ip_type() {
                  local ip="$1"
                  ${pkgs.gnugrep}/bin/grep -qE '^100\.(6[4-9]|[7-9][0-9]|1[0-1][0-9]|12[0-7])\.' <<< "$ip" \
                    && echo "tailscale" && return
                  ${pkgs.gnugrep}/bin/grep -qE '^(10\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.|100\.)' <<< "$ip" \
                    && echo "private" && return
                  echo "public"
                }

                geo_location() {
                  local ip="$1" geo city region country isp loc
                  geo=$(${pkgs.curl}/bin/curl -s \
                    "http://ip-api.com/json/$ip?fields=status,country,regionName,city,isp" 2>/dev/null)
                  [ "$(echo "$geo" | ${pkgs.jq}/bin/jq -r '.status')" != "success" ] \
                    && echo "Unknown" && return
                  city=$(echo    "$geo" | ${pkgs.jq}/bin/jq -r '.city       // ""')
                  region=$(echo  "$geo" | ${pkgs.jq}/bin/jq -r '.regionName // ""')
                  country=$(echo "$geo" | ${pkgs.jq}/bin/jq -r '.country    // "Unknown"')
                  isp=$(echo     "$geo" | ${pkgs.jq}/bin/jq -r '.isp        // ""')
                  loc="$city, $region, $country"
                  [ -n "$isp" ] && loc="$loc (ISP: $isp)"
                  echo "$loc"
                }

                tailscale_hostname() {
                  local ip="$1" result
                  result=$(${pkgs.tailscale}/bin/tailscale status --json 2>/dev/null \
                    | ${pkgs.jq}/bin/jq -r --arg ip "$ip" \
                      '.Peer[] | select(.TailscaleIPs[]? == $ip) | .HostName')
                  [ -n "$result" ] && [ "$result" != "null" ] && echo "$result" && return
                  result=$(${pkgs.tailscale}/bin/tailscale status 2>/dev/null \
                    | ${pkgs.gnugrep}/bin/grep "$ip" | ${pkgs.gawk}/bin/awk '{print $2}')
                  echo "''${result:-Not available}"
                }

                resolve_hostname() {
                  local ip="$1" is_private="$2"
                  local result mac mdns netbios

                  result=$(${pkgs.coreutils}/bin/timeout 2 ${pkgs.dnsutils}/bin/host "$ip" 2>/dev/null \
                    | ${pkgs.gnugrep}/bin/grep "domain name pointer" \
                    | ${pkgs.gawk}/bin/awk '{print $NF}' \
                    | ${pkgs.gnused}/bin/sed 's/\.$//' | head -n1)
                  [ -n "$result" ] && [ "$result" != "Host" ] && echo "$result" && return

                  result=$(${pkgs.coreutils}/bin/timeout 2 ${pkgs.glibc.bin}/bin/getent hosts "$ip" 2>/dev/null \
                    | ${pkgs.gawk}/bin/awk '{print $2}')
                  [ -n "$result" ] && echo "$result" && return

                  mdns=$(${pkgs.coreutils}/bin/timeout 2 ${pkgs.avahi}/bin/avahi-resolve-address "$ip" 2>/dev/null \
                    | ${pkgs.gawk}/bin/awk '{print $2}')
                  if [ -n "$mdns" ]; then
                    mac=""
                    [ "$is_private" = "true" ] && mac=$(${pkgs.iproute2}/bin/ip neigh show "$ip" 2>/dev/null \
                      | ${pkgs.gawk}/bin/awk '{print $5}' \
                      | ${pkgs.gnugrep}/bin/grep -E '^([0-9a-f]{2}:){5}[0-9a-f]{2}' | head -n1)
                    echo "$(echo "$mdns" | ${pkgs.gnused}/bin/sed 's/\.local$//') (MAC: $mac)"
                    return
                  fi

                  mac=$(${pkgs.iproute2}/bin/ip neigh show "$ip" 2>/dev/null \
                    | ${pkgs.gawk}/bin/awk '{print $5}' | head -n1)
                  if [ -n "$mac" ] && [ "$mac" != "FAILED" ]; then
                    if command -v ${pkgs.samba}/bin/nmblookup >/dev/null 2>&1; then
                      netbios=$(${pkgs.coreutils}/bin/timeout 2 ${pkgs.samba}/bin/nmblookup -A "$ip" 2>/dev/null \
                        | ${pkgs.gnugrep}/bin/grep '<00>' | ${pkgs.gnugrep}/bin/grep -v 'GROUP' \
                        | ${pkgs.gawk}/bin/awk '{print $1}' | head -n1)
                      [ -n "$netbios" ] && echo "$netbios (MAC: $mac)" && return
                    fi
                    echo "Unknown device (MAC: $mac)"
                    return
                  fi

                  echo "Not available"
                }

                IP_TYPE=$(ip_type "$HOST")

                case "$IP_TYPE" in
                  tailscale) LOCATION="Tailscale VPN" ;;
                  private)   LOCATION="Local Network" ;;
                  public)    LOCATION=$(geo_location "$HOST") ;;
                esac

                IS_PRIVATE="false"
                [ "$IP_TYPE" = "private" ] && IS_PRIVATE="true"

                case "$IP_TYPE" in
                  tailscale) HOSTNAME=$(tailscale_hostname "$HOST") ;;
                  *)         HOSTNAME=$(resolve_hostname "$HOST" "$IS_PRIVATE") ;;
                esac

                echo "Subject: SSH $ACTION on $(${pkgs.inetutils}/bin/hostname)

                User:       $USER
                Action:     $ACTION
                IP Address: $HOST
                Hostname:   $HOSTNAME
                Location:   $LOCATION
                Time:       $TIMESTAMP" | ${pkgs.msmtp}/bin/msmtp -a gmail savoury.nathaniel@gmail.com
              '';
            };
          };
        };
      };
    };
}
