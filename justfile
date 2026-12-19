default: all

fmt:
    uv run ruff format .

fmt-check:
    uv run --locked ruff format --check .

lint:
    uv run --locked ruff check .

typecheck:
    uv run --locked ty check

test:
    uv run --locked pytest

all: fmt-check lint typecheck test

# Run local CI parity checks for the current OS (override via LOCAL_CI_OS_OVERRIDE=Linux|Darwin; pass --dry-run to preview)
[group('workflow')]
[positional-arguments]
ci-local *args:
    #!/usr/bin/env bash
    set -euo pipefail
    export UV_LOCKED=1
    dry_run=0
    for arg in "$@"; do
        case "$arg" in
            --dry-run) dry_run=1 ;;
            *) echo "Unknown option for ci-local: $arg (supported: --dry-run)" >&2; exit 2 ;;
        esac
    done
    raw_os="${LOCAL_CI_OS_OVERRIDE:-$(uname -s)}"
    case "$raw_os" in
        Darwin|darwin|macOS|macos) target_os="macos" ;;
        Linux|linux)               target_os="linux" ;;
        *) echo "Unsupported OS for ci-local: ${raw_os}" >&2; exit 1 ;;
    esac
    echo "[ci-local] target_os=${target_os} (portable suite)"
    if [ "$dry_run" -eq 0 ]; then
        command -v uv >/dev/null 2>&1 || { echo "Missing prerequisite 'uv'. Install via: brew install uv" >&2; exit 1; }
    fi
    steps=(fmt-check lint typecheck test)
    for step in "${steps[@]}"; do
        echo "[ci-local] -> just ${step}"
        if [ "$dry_run" -eq 0 ]; then
            just "$step"
        fi
    done
