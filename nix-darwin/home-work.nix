# Work machine (aarch64-darwin, latest nixpkgs / home-manager).
{
  config,
  lib,
  pkgs,
  ...
}: {
  programs.git = {
    settings = {
      alias = {
        btm = ''
          !main=$(git branch | grep -o -m1 '\(develop\|main\|master\)') current=$(git rev-parse --abbrev-ref HEAD) && set -x && git fetch --prune && if [[ "$main" == "$current" ]]; then git pull --ff-only origin "$main"; else git fetch origin "$main:$main"; fi && if [[ "$main" != "$current" ]] ; then git checkout "$main" && git branch -d "$current"; fi
        '';
      };
      rebase.autoStash = true;
    };
    includes = [
      {
        path = "${config.home.homeDirectory}/.config/git/config.gn-matt-b";
      }
      {
        path = "${config.home.homeDirectory}/.config/git/config.mattjbray";
        condition = "gitdir:~/code/mattjbray/";
      }
    ];
  };

  home.file.".config/git/config.gn-matt-b" = {
    text = ''
      [commit]
          gpgSign = true
      [core]
          sshCommand = ssh -i ${config.home.homeDirectory}/.ssh/gn-matt-b.id_ed25519 -o IdentityAgent=none
      [github]
          user = gn-matt-b
      [gpg]
          format = ssh
      [gpg "ssh"]
          program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign"
      [user]
          name = Matt B
          email = matt.b@goodnotesapp.com
          signingkey = ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID2zrMDsXoH4wIdfJydSdS4txKj4F+wINQNAzGnt8pYm
    '';
  };

  programs.neovim = {
    # Keep the pre-26.05 provider defaults.
    withPython3 = true;
    withRuby = true;
    # ~/.config/nvim is symlinked from this repo, so don't write init.lua there.
    sideloadInitLua = true;
  };

  programs.ssh = {
    enableDefaultConfig = false;
    settings."*" = {
      AddKeysToAgent = "yes";
      UseKeychain = "yes";
      IdentityAgent = "\"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock\"";
    };
  };

  programs.zsh = {
    profileExtra = ''
      # Token is read through the keychain
      # export LITELLM_API_KEY="REDACTED"
      # export ANTHROPIC_AUTH_TOKEN="$LITELLM_API_KEY"
      export ANTHROPIC_BASE_URL="https://litellm.internal-ai.goodnotesbeta.com"
      export ANTHROPIC_MODEL="sonnet"
      export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1
      export DD_PAT="REDACTED"
    '';
    initContent = ''
      # claude with personal account: bypass the work LiteLLM gateway
      claude-personal() {
        env -u ANTHROPIC_AUTH_TOKEN \
            -u ANTHROPIC_BASE_URL \
            -u ANTHROPIC_MODEL \
            -u CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY \
            -u LITELLM_API_KEY \
            CLAUDE_CONFIG_DIR="$HOME/.claude-personal" \
            claude "$@"
      }

      gke-pod-log() {
        if [ -z "$1" ] || [ -z "$2" ]; then
          echo "Usage: gke-pod-log PROJECT_ID POD_ID [START_TIMESTAMP:$(date-ts --date "1 day ago")]"
          return 1
        fi
        local DEFAULT_TS=$(date-ts --date "1 day ago")
        local TS="''${3:-$DEFAULT_TS}"
        local QUERY="resource.labels.pod_name=''${2} AND timestamp>=\"''${TS}\""
        gcloud --project "$1" \
            logging read "$QUERY" \
            --format='value(receiveTimestamp, firstof(textPayload, jsonPayload.message))' \
            --order asc
      }

      mksudo() {
        MINS="''${1:-5}"
        SECS=$(( $MINS * 60 ))
        echo Temporarily granting sudo access to $USER for "$MINS"m...
        DOREVOKE="echo Revoking... && dseditgroup -o edit -d $USER -t user admin && echo Revoked."
        DOGRANT="dseditgroup -o edit -a $USER -t user admin && echo Granted."
        su admin -c "sudo bash -c \"trap \\\"$DOREVOKE\\\" EXIT && "$DOGRANT" && sleep $SECS\""
      }

    '';
  };
}
