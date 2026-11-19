#!/bin/sh
set -eu

case "$(uname -s):$(uname -m)" in
  Linux:x86_64|Linux:amd64) arch=amd64 ;;
  Linux:aarch64|Linux:arm64) arch=arm64 ;;
  *) printf '%s\n' 'Only Linux amd64 and arm64 are supported.' >&2; exit 1 ;;
esac

install_dir="$HOME/.local/lib/docker-sandboxes"
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT
trap 'exit 1' HUP INT TERM

curl -fsSL "https://github.com/docker/sbx-releases/releases/latest/download/DockerSandboxes-linux-${arch}.tar.gz" -o "$tmp_dir/sbx.tar.gz"
tar -xzf "$tmp_dir/sbx.tar.gz" -C "$tmp_dir"
cd "$tmp_dir/docker-sbx"

{
  install -CDvm755 sbx "$install_dir/bin/sbx"
  install -CDvm755 libsailor.so "$install_dir/libexec/lib/libsailor.so"
  install -Cvm755 docker-docklet containerd-shim-nerdbox-* mkfs.* "$install_dir/libexec/"
  install -Cvm644 nerdbox-kernel-* nerdbox-rootfs-*.erofs sailor-rootfs-*.erofs "$install_dir/libexec/"
  rm -fv "$install_dir/bin/sbx-version.json"
  mkdir -p "$HOME/.local/bin"
  if [ "$(readlink "$HOME/.local/bin/sbx" || true)" != "$install_dir/bin/sbx" ]; then
    ln -sfnvT "$install_dir/bin/sbx" "$HOME/.local/bin/sbx"
  fi
} > "$tmp_dir/changes"
"$HOME/.local/bin/sbx" --version
if [ -s "$tmp_dir/changes" ]; then
  printf '%s\n' 'Docker Sandboxes installed or updated.'
fi
