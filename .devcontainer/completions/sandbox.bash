# shellcheck shell=bash
# sandbox.bash — bash/zsh completion for the top-level `sandbox` dispatcher.
#
# Re-dispatches into the area-specific completion functions by shifting
# COMP_WORDS one position left.  Plan reference: §7 (`sandbox` dispatcher).

if [[ -z "${__SANDBOX_LIB_COMPLETION_LOADED:-}" ]]; then
    __sandbox_self="${BASH_SOURCE[0]:-${(%):-%N}}"
    __sandbox_dir="$(cd "$(dirname "$__sandbox_self")" && pwd)"
    # shellcheck disable=SC1091
    source "$__sandbox_dir/sandbox-lib-completion.bash"
fi

# Lazy-source the area completion files when needed.  Looks first in the same
# directory as this file, then in the well-known host-wide locations.
__sandbox_load_area() {
    local area="$1"
    local fn="_sandbox_${area}"
    if declare -F "$fn" >/dev/null 2>&1; then
        return 0
    fi
    local file="sandbox-${area}.bash"
    local d candidate
    local -a dirs=()
    # Same-dir as this file (set at source time).
    if [[ -n "${__SANDBOX_COMPLETION_DIR:-}" ]]; then
        dirs+=("$__SANDBOX_COMPLETION_DIR")
    fi
    dirs+=( \
        "$HOME/.local/share/bash-completion/completions" \
        "/etc/bash_completion.d" \
        "/usr/local/etc/bash_completion.d" \
        "/opt/homebrew/etc/bash_completion.d" \
    )
    for d in "${dirs[@]}"; do
        candidate="$d/$file"
        if [[ -r "$candidate" ]]; then
            # shellcheck disable=SC1090
            source "$candidate"
            return 0
        fi
    done
    return 1
}

# Record this file's directory so __sandbox_load_area can find siblings.
__SANDBOX_COMPLETION_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd 2>/dev/null)"

_sandbox() {
    COMPREPLY=()
    local cur="${COMP_WORDS[COMP_CWORD]:-}"

    if (( COMP_CWORD == 1 )); then
        local -a opts
        opts=( "${__SANDBOX_AREAS[@]}" status --help )
        __sandbox_offer "${opts[@]}"
        return 0
    fi

    local area="${COMP_WORDS[1]}"
    case "$area" in
        services|devcontainer|firewall|planq|emulator|observability)
            __sandbox_load_area "$area" || return 0
            # Shift words: argv[0] becomes manage-<area>.sh, then drop "sandbox"
            # and pretend the user invoked the area script directly.
            local -a saved_words=( "${COMP_WORDS[@]}" )
            local saved_cword=$COMP_CWORD
            COMP_WORDS=( "manage-${area}.sh" "${saved_words[@]:2}" )
            COMP_CWORD=$(( saved_cword - 1 ))
            "_sandbox_${area}"
            COMP_WORDS=( "${saved_words[@]}" )
            COMP_CWORD=$saved_cword
            return 0
            ;;
        status|--help)
            return 0
            ;;
    esac
    return 0
}

complete -F _sandbox sandbox
