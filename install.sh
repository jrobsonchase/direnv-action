#!/usr/bin/env bash
#
# Install direnv from an attested GitHub release.
#
set -euo pipefail

{ # Prevent execution if this script was only partially downloaded

  log() {
    echo "[installer] $*" >&2
  }

  die() {
    log "$@"
    exit 1
  }

  at_exit() {
    ret=$?
    if [[ -n "${download_path:-}" ]]; then
      rm -f -- "$download_path"
    fi
    if [[ -n "${download_dir:-}" ]]; then
      rmdir -- "$download_dir"
    fi
    if [[ $ret -gt 0 ]]; then
      log "the script failed with error $ret.\n" \
        "\n" \
        "To report installation errors, submit an issue to\n" \
        "    https://github.com/direnv/direnv/issues/new/choose"
    fi
    exit "$ret"
  }
  trap at_exit EXIT

  command -v gh >/dev/null 2>&1 || die "installation requires the GitHub CLI (gh)"

  kernel=$(uname -s | tr "[:upper:]" "[:lower:]")
  exe=
  case "${kernel}" in
    msys*|mingw*)
      kernel=windows
      exe=.exe
      ;;
  esac
  case "$(uname -m)" in
    x86_64)
      machine=amd64
      ;;
    i686 | i386)
      machine=386
      ;;
    aarch64 | arm64)
      machine=arm64
      ;;
    *)
      die "Machine $(uname -m) not supported by the installer.\n" \
        "Go to https://direnv for alternate installation methods."
      ;;
  esac
  log "kernel=$kernel machine=$machine"

  : "${use_sudo:=}"
  : "${bin_path:=}"

  if [[ -z "$bin_path" ]]; then
    log "bin_path is not set, you can set bin_path to specify the installation path"
    log "e.g. export bin_path=/path/to/installation before installing"
    log "looking for a writeable path from PATH environment variable"
    for path in $(echo "$PATH" | tr ':' '\n'); do
      if [[ -w $path ]]; then
        bin_path=$path
        break
      fi
    done
  fi
  if [[ -z "$bin_path" ]]; then
    die "did not find a writeable path in $PATH"
  fi
  echo "bin_path=$bin_path"

  release_tag=${version:-}
  if [[ -z "$release_tag" ]]; then
    release_tag=$(gh release view --repo github.com/direnv/direnv --json tagName --jq '.tagName')
  fi
  [[ -n "$release_tag" ]] || die "could not resolve the latest direnv release"
  echo "release=$release_tag"

  log "verifying release attestation"
  gh release verify "$release_tag" --repo github.com/direnv/direnv

  asset_name="direnv.$kernel-$machine$exe"
  download_dir=$(mktemp -d "$bin_path/.direnv.XXXXXX")
  download_path="$download_dir/$asset_name"
  log "downloading $asset_name"
  gh release download "$release_tag" --repo github.com/direnv/direnv \
    --pattern "$asset_name" --dir "$download_dir"

  log "verifying downloaded asset"
  gh release verify-asset "$release_tag" "$download_path" --repo github.com/direnv/direnv

  chmod a+x "$download_path"
  mv -f -- "$download_path" "$bin_path/direnv$exe"

  cat <<DONE

The direnv binary is now available in:

    $bin_path/direnv$exe

The last step is to configure your shell to use it. For example for bash, add
the following lines at the end of your ~/.bashrc:

    eval "\$(direnv hook bash)"

Then restart the shell.

For other shells, see https://direnv.net/docs/hook.html

Thanks!
DONE
}
