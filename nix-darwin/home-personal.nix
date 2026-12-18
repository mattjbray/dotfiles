# Personal machine (x86_64-darwin, frozen on nixpkgs / home-manager 25.05).
{
  config,
  lib,
  pkgs,
  ...
}: {
  programs.git = {
    aliases = {
      btm = ''
        !main=$(git branch | grep -o -m1 '\(develop\|main\|master\)') current=$(git rev-parse --abbrev-ref HEAD) && set -x && git fetch --prune && if [[ "$main" == "$current" ]]; then git pull --ff-only origin "$main"; else git fetch origin "$main:$main"; fi && if [[ "$main" != "$current" ]] ; then git checkout "$main" && git branch -d "$current"; fi
      '';
    };
    extraConfig = {
      rebase.autoStash = true;
    };
    includes = [
      {
        path = "${config.home.homeDirectory}/.config/git/config.mattjbray";
      }
    ];
  };
}
