# ⚡ ECIP Releases

Binary releases for [ECIP — Enterprise Code Intelligence Platform](https://github.com/ecip-ninja/ecip).

## Install

```bash
curl -sSfL https://raw.githubusercontent.com/ecip-ninja/ecip-releases/main/install.sh | bash
```

## Supported platforms

| Platform | Binary |
|----------|--------|
| macOS arm64 (Apple Silicon) | `ecip-macos-arm64` |
| macOS x86_64 (Intel) | `ecip-macos-x86_64` |
| Linux x86_64 | `ecip-linux-x86_64` |
| Linux arm64 | `ecip-linux-arm64` |

Each release includes a `checksums.txt` with SHA256 hashes verified by `install.sh`.

## After installing

```bash
ecip init   # interactive setup wizard (~60 seconds)
```
