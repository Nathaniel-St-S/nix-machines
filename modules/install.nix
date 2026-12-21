{ lib, ... }:
{
  perSystem = { pkgs, ... }: {
    apps.install = {
      type = "app";
      program = lib.getExe (
        pkgs.writeShellApplication {
          name = "install-host";
          runtimeInputs = with pkgs; [
            jq
            age
            openssh
            sshpass
            git
            nixos-anywhere
          ];
          text = /* bash */ ''
            usage() {
              echo "usage: install-host [-u USER] [-p PHASES] HOST TARGET" >&2
              exit 1
            }

            user=""
            phases=""
            while getopts "u:p:h" opt; do
              case $opt in
                u) user=$OPTARG ;;
                p) phases=$OPTARG ;;
                *) usage ;;
              esac
            done
            shift $((OPTIND - 1))
            [[ $# -eq 2 ]] || usage
            host=$1
            target=$2

            work=$(mktemp -d)
            trap 'rm -rf "$work"' EXIT

            email="savoury.nathaniel@gmail.com"
            files="$work/files"       # root on the new machine.
            repo="$work/secrets"      # secrets repo to be cloned and wiped.
            id="$work/identity.txt"
            hw="$PWD/modules/hosts/$host"
            ssh_opts=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null)
            remote="root@$target"

            cfg() { nix eval --raw ".#nixosConfigurations.$host.config.$1"; }

            [[ -n $user ]] || user=$(cfg my.username)
            persist=$(nix eval --json ".#nixosConfigurations.$host.config.my.persistence.enable")
            age_path=$(nix eval --raw ".#nixosConfigurations.$host.config.age.identityPaths" --apply 'builtins.head')

            # specific age and ssh paths in case of impermanence
            age_key="$files$age_path"
            if [[ $persist == true ]]; then
              ssh_dir="$files/persist/home/$user/.ssh"
              home_dir="/persist/home/$user"
            else
              ssh_dir="$files/home/$user/.ssh"
              home_dir="/home/$user"
            fi

            # hardware report from the target itself; tracked so the flake can see it
            if [[ -n ''${SSHPASS:-} ]]; then
              sshpass -e ssh-copy-id "''${ssh_opts[@]}" "$remote"
            fi
            mkdir -p "$hw"
            ssh "''${ssh_opts[@]}" "$remote" "nix --extra-experimental-features 'nix-command flakes' run nixpkgs#nixos-facter -- -o /tmp/facter.json"
            scp "''${ssh_opts[@]}" "$remote:/tmp/facter.json" "$hw/facter.json"
            git add --intent-to-add -f "$hw/facter.json"

            mkdir -p "$(dirname "$age_key")" "$ssh_dir"
            chmod 700 "$ssh_dir"
            # new age and ssh keys for the machine. nothing should be persisted on the machine running the command.
            age-keygen -o "$age_key"
            chmod 600 "$age_key"
            ssh-keygen -q -t ed25519 -N "" -C "$email" -f "$ssh_dir/id_ed25519"
            pub=$(age-keygen -y "$age_key")

            # clone the secrets repo and record the new machines's public keys
            git clone git@codeberg.org:Nathaniel-St-S/secrets.git "$repo"
            mkdir -p "$repo/hosts/$host"
            printf '%s\n' "$pub" > "$repo/hosts/$host/age-key.pub"
            cp "$ssh_dir/id_ed25519.pub" "$repo/hosts/$host/ssh-key.pub"

            sudo cat /persist/etc/age/key.txt | tee "$id" > /dev/null
            chmod 600 "$id"

            # re-encrypt only the files the new machine will be using.
            rules=$(nix eval --json --file "$repo/secrets.nix")
            while IFS= read -r file; do
              mapfile -t recipients < <(jq -r --arg f "$file" '.[$f].publicKeys[] | "-r", .' <<< "$rules")
              path="$repo/$file"
              age -d -i "$id" "$path" | age "''${recipients[@]}" -o "$path.new"
              mv -f "$path.new" "$path"
            done < <(jq -r --arg pub "$pub" 'to_entries[] | select(.value.publicKeys | index($pub)) | .key' <<< "$rules")
            # adding new keys to secrets since it will be wiped on boot.
            git -C "$repo" add -A
            git -C "$repo" commit -m "add $host"
            git -C "$repo" push

            # pick up the new secrets revision, then install
            nix flake update secrets
            args=()
            [[ -z ''${SSHPASS:-} ]] || args+=(--env-password)
            [[ -z $phases ]] || args+=(--phases "$phases")
            nixos-anywhere --flake ".#$host" "''${args[@]}" --extra-files "$files" --chown "$home_dir" 1000:100 --target-host "$remote"
            echo "Installed $host. Commit modules/hosts/$host/facter.json and flake.lock in the dotfiles repo."
          '';
        }
      );
    };
  };
}
