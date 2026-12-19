# shellcheck shell=bash
# sandbox-planq.bash — bash/zsh completion for manage-planq.sh and
# sandbox-planq.
#
# Plan reference: plans/plan-script-rewrite-phase-6-shell-completion.md §7
# (`manage-planq.sh`).

if [[ -z "${__SANDBOX_LIB_COMPLETION_LOADED:-}" ]]; then
    __sandbox_self="${BASH_SOURCE[0]:-${(%):-%N}}"
    __sandbox_dir="$(cd "$(dirname "$__sandbox_self")" && pwd)"
    # shellcheck disable=SC1091
    source "$__sandbox_dir/sandbox-lib-completion.bash"
fi

_sandbox_planq() {
    COMPREPLY=()
    local cur="${COMP_WORDS[COMP_CWORD]:-}"

    if __sandbox_cur_is_flag; then
        __sandbox_offer "${__SANDBOX_FLAGS_PLANQ[@]}"
        return 0
    fi

    # Word 1: verb.
    if (( COMP_CWORD == 1 )); then
        __sandbox_offer "${__SANDBOX_VERBS_PLANQ[@]}"
        return 0
    fi

    local verb="${COMP_WORDS[1]}"

    # Word 2: category (only `settings` today).
    if (( COMP_CWORD == 2 )); then
        case "$verb" in
            get|set|status)
                __sandbox_offer settings
                return 0
                ;;
        esac
        __sandbox_offer "${__SANDBOX_FLAGS_PLANQ[@]}"
        return 0
    fi

    # Word 3: KEY (for get/set).  status takes no KEY.
    if (( COMP_CWORD == 3 )); then
        case "$verb" in
            get|set)
                local cands
                cands="$(_sandbox_complete_setting_key "$cur")"
                COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
                return 0
                ;;
        esac
    fi

    # Word 4 (VALUE for `set`): no completion — freeform.  Fall through to
    # offering the global flags.
    __sandbox_offer "${__SANDBOX_FLAGS_PLANQ[@]}"
    return 0
}

complete -F _sandbox_planq manage-planq.sh sandbox-planq
