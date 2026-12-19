# shellcheck shell=bash
# sandbox-firewall.bash — bash/zsh completion for manage-firewall.sh and
# sandbox-firewall.
#
# This is a thin wrapper around _sandbox_devcontainer's positional logic with
# `firewall` baked in as the component.  Plan reference: plan §7
# (`manage-firewall.sh`).

if [[ -z "${__SANDBOX_LIB_COMPLETION_LOADED:-}" ]]; then
    __sandbox_self="${BASH_SOURCE[0]:-${(%):-%N}}"
    __sandbox_dir="$(cd "$(dirname "$__sandbox_self")" && pwd)"
    # shellcheck disable=SC1091
    source "$__sandbox_dir/sandbox-lib-completion.bash"
fi

_sandbox_firewall() {
    COMPREPLY=()
    local cur="${COMP_WORDS[COMP_CWORD]:-}"
    local prev="${COMP_WORDS[COMP_CWORD-1]:-}"

    local -a flags_allowed
    if __sandbox_invocation_is_worktree; then
        flags_allowed=( "${__SANDBOX_FLAGS_DEVCONTAINER_WORKTREE[@]}" )
    else
        flags_allowed=( "${__SANDBOX_FLAGS_DEVCONTAINER_HOST[@]}" )
    fi

    case "$prev" in
        --project|--projects|--worktree)
            if ! __sandbox_invocation_is_worktree; then
                local cands
                cands="$(_sandbox_complete_project_name "$cur")"
                COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
            fi
            return 0
            ;;
    esac

    if __sandbox_cur_is_flag; then
        __sandbox_offer "${flags_allowed[@]}"
        return 0
    fi

    # Word 1: verb.
    if (( COMP_CWORD == 1 )); then
        __sandbox_offer "${__SANDBOX_VERBS_FIREWALL[@]}"
        return 0
    fi

    local verb="${COMP_WORDS[1]}"

    # Word 2 depends on verb.
    if (( COMP_CWORD == 2 )); then
        case "$verb" in
            remove)
                local cands
                cands="$(_sandbox_complete_domain "$cur")"
                COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
                return 0
                ;;
            add)
                COMPREPLY=()
                return 0
                ;;
            *)
                __sandbox_offer "${flags_allowed[@]}"
                return 0
                ;;
        esac
    fi

    # Word 3+: scope flags (and continuing domain completion for remove).
    case "$verb" in
        remove)
            local cands
            cands="$(_sandbox_complete_domain "$cur")"
            COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
            return 0
            ;;
    esac

    __sandbox_offer "${flags_allowed[@]}"
    return 0
}

complete -F _sandbox_firewall manage-firewall.sh sandbox-firewall
