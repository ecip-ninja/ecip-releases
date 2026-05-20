#!/usr/bin/env bash
# ECIP install script — downloads the latest release binary and verifies its checksum.
#
# On macOS, Homebrew is the preferred install method:
#   brew tap ecip-ninja/ecip && brew install ecip
#
# For Linux or curl-based install on any OS:
#   curl -sSfL https://ecip.dev/install.sh | bash

set -euo pipefail

REPO="ecip-ninja/ecip-releases"
BIN_NAME="ecip"
INSTALL_DIR="${ECIP_INSTALL_DIR:-$HOME/.local/bin}"

# ── Platform detection ────────────────────────────────────────────────────────
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)

case "$OS" in
  linux)   OS_TAG="linux" ;;
  darwin)  OS_TAG="macos" ;;
  *)       echo "Unsupported OS: $OS"; exit 1 ;;
esac

case "$ARCH" in
  x86_64)          ARCH_TAG="x86_64" ;;
  arm64 | aarch64) ARCH_TAG="arm64"  ;;
  *)               echo "Unsupported arch: $ARCH"; exit 1 ;;
esac

ARTIFACT="ecip-${OS_TAG}-${ARCH_TAG}"

echo ""
echo "  ⚡ Installing ECIP — Enterprise Code Intelligence Platform"
echo "     Platform: ${OS_TAG}/${ARCH_TAG}"
echo ""
if [ "$OS_TAG" = "macos" ] && command -v brew >/dev/null 2>&1; then
  echo "  · Tip: On macOS you can also install via Homebrew:"
  echo "      brew tap ecip-ninja/ecip && brew install ecip"
  echo ""
fi

# ── Resolve latest release ────────────────────────────────────────────────────
LATEST=$(curl -sSf "https://api.github.com/repos/${REPO}/releases/latest" \
  | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')

if [ -z "$LATEST" ]; then
  echo "  ✗ Could not determine latest release. Check your internet connection."
  exit 1
fi

BASE_URL="https://github.com/${REPO}/releases/download/${LATEST}"
echo "     Version:  ${LATEST}"

mkdir -p "$INSTALL_DIR"

# ── Download binary + checksum manifest ──────────────────────────────────────
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

echo "  · Downloading binary..."
curl -sSfL "${BASE_URL}/${ARTIFACT}" -o "${TMP_DIR}/${BIN_NAME}"

echo "  · Verifying checksum..."
curl -sSfL "${BASE_URL}/checksums.txt" -o "${TMP_DIR}/checksums.txt"

# checksums.txt format: "<sha256>  <filename>" (sha256sum / shasum standard)
EXPECTED=$(grep " ${ARTIFACT}$" "${TMP_DIR}/checksums.txt" | awk '{print $1}')
if [ -z "$EXPECTED" ]; then
  echo "  ✗ Checksum entry for ${ARTIFACT} not found in release manifest."
  exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL=$(sha256sum "${TMP_DIR}/${BIN_NAME}" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  ACTUAL=$(shasum -a 256 "${TMP_DIR}/${BIN_NAME}" | awk '{print $1}')
else
  echo "  ✗ No sha256sum or shasum available — cannot verify download."
  exit 1
fi

if [ "$ACTUAL" != "$EXPECTED" ]; then
  echo "  ✗ Checksum mismatch!"
  echo "     Expected: ${EXPECTED}"
  echo "     Got:      ${ACTUAL}"
  echo "     The download may be corrupt or tampered with. Aborting."
  exit 1
fi

echo "  ✓ Checksum verified"

# ── Install ───────────────────────────────────────────────────────────────────
install -m 755 "${TMP_DIR}/${BIN_NAME}" "$INSTALL_DIR/$BIN_NAME"
echo "  ✓ Installed to $INSTALL_DIR/$BIN_NAME"

# ── Auto-add to PATH ──────────────────────────────────────────────────────────
add_to_path() {
  local profile="$1"
  # shellcheck disable=SC2016
  local line='export PATH="$HOME/.local/bin:$PATH"'
  if [ -f "$profile" ] && ! grep -q '.local/bin' "$profile" 2>/dev/null; then
    { echo ""; echo "# ecip"; echo "$line"; } >> "$profile"
    echo "  ✓ Added \$HOME/.local/bin to PATH in $profile"
    echo "     Run: source $profile"
  fi
}

if ! echo "$PATH" | grep -q "$INSTALL_DIR"; then
  echo ""
  echo "  · $INSTALL_DIR is not in your PATH — fixing that now..."
  CURRENT_SHELL="$(basename "${SHELL:-bash}")"
  case "$CURRENT_SHELL" in
    zsh)
      add_to_path "$HOME/.zshrc"
      export PATH="$INSTALL_DIR:$PATH"
      ;;
    bash)
      if [ -f "$HOME/.bash_profile" ]; then
        add_to_path "$HOME/.bash_profile"
      else
        add_to_path "$HOME/.bashrc"
      fi
      export PATH="$INSTALL_DIR:$PATH"
      ;;
    fish)
      if command -v fish >/dev/null 2>&1; then
        fish -c "fish_add_path $INSTALL_DIR" 2>/dev/null || true
        echo "  ✓ Added $INSTALL_DIR to fish universal path"
      fi
      export PATH="$INSTALL_DIR:$PATH"
      ;;
    *)
      echo "  · Add this to your shell profile manually:"
      echo "      export PATH=\"\$HOME/.local/bin:\$PATH\""
      export PATH="$INSTALL_DIR:$PATH"
      ;;
  esac
fi

# ── Verify ────────────────────────────────────────────────────────────────────
echo ""
if command -v ecip >/dev/null 2>&1; then
  VERSION=$(ecip --version 2>/dev/null || echo "unknown")
  echo "  ✓ ecip is ready: $VERSION"
else
  echo "  · ecip installed. Open a new terminal (or source your profile) to use it."
fi

# ── Next step ─────────────────────────────────────────────────────────────────
echo ""
echo "  ─────────────────────────────────────────────────────"
echo "  → Run the setup wizard:"
echo ""
echo "      ecip init"
echo ""
echo "    It takes ~60 seconds and walks you through:"
echo "      · Indexing your codebase"
echo "      · Configuring an LLM (Anthropic, OpenAI, internal, Ollama)"
echo "      · Installing git hooks (pre-push risk gate)"
echo "      · Opening the web UI"
echo "  ─────────────────────────────────────────────────────"
echo ""
echo "  Docs: https://github.com/ecip-ninja/ecip#readme"
echo ""
