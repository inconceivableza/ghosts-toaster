# shellcheck shell=bash
# sandbox-observability.bash — bash/zsh completion for manage-observability.sh
# and sandbox-observability.
#
# Plan reference: plans/plan-script-rewrite-phase-6-shell-completion.md §7
# (`manage-observability.sh`).

if [[ -z "${__SANDBOX_LIB_COMPLETION_LOADED:-}" ]]; then
    __sandbox_self="${BASH_SOURCE[0]:-${(%):-%N}}"
    __sandbox_dir="$(cd "$(dirname "$__sandbox_self")" && pwd)"
    # shellcheck disable=SC1091
    source "$__sandbox_dir/sandbox-lib-completion.bash"
fi

_sandbox_observability() {
    COMPREPLY=()
    local cur="${COMP_WORDS[COMP_CWORD]:-}"

    if __sandbox_cur_is_flag; then
        __sandbox_offer "${__SANDBOX_FLAGS_OBSERVABILITY[@]}"
        return 0
    fi

    if (( COMP_CWORD == 1 )); then
        __sandbox_offer "${__SANDBOX_VERBS_OBSERVABILITY[@]}"
        return 0
    fi

    local verb="${COMP_WORDS[1]}"

    if (( COMP_CWORD == 2 )); then
        __sandbox_offer "${__SANDBOX_OBS_TARGETS[@]}"
        return 0
    fi

    # Word 3+ — only `rebuild` accepts -c/-d/-s/-a flags.
    if [[ "$verb" == "rebuild" ]]; then
        __sandbox_offer "${__SANDBOX_REBUILD_FLAGS[@]}"
        return 0
    fi

    __sandbox_offer "${__SANDBOX_FLAGS_OBSERVABILITY[@]}"
    return 0
}

complete -F _sandbox_observability manage-observability.sh sandbox-observability
