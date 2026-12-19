# shellcheck shell=bash
# sandbox-services.bash — bash/zsh completion for manage-services.sh and
# sandbox-services.
#
# Plan reference: plans/plan-script-rewrite-phase-6-shell-completion.md §7
# (`manage-services.sh`).

# Source the shared library if not already loaded.  Resolve relative to this
# file so the install-time absolute path works regardless of cwd.
if [[ -z "${__SANDBOX_LIB_COMPLETION_LOADED:-}" ]]; then
    __sandbox_self="${BASH_SOURCE[0]:-${(%):-%N}}"
    __sandbox_dir="$(cd "$(dirname "$__sandbox_self")" && pwd)"
    # shellcheck disable=SC1091
    source "$__sandbox_dir/sandbox-lib-completion.bash"
fi

_sandbox_services() {
    COMPREPLY=()
    local cur="${COMP_WORDS[COMP_CWORD]:-}"
    local prev="${COMP_WORDS[COMP_CWORD-1]:-}"

    # Flag-value completion: --project / --projects / --worktree take project names.
    case "$prev" in
        --project|--projects|--worktree)
            local cands
            cands="$(_sandbox_complete_project_name "$cur")"
            COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
            return 0
            ;;
    esac

    # Cursor on a flag (starts with '-'): static allow-list.
    if __sandbox_cur_is_flag; then
        __sandbox_offer "${__SANDBOX_FLAGS_SERVICES[@]}"
        return 0
    fi

    # Word 1: verb.
    if (( COMP_CWORD == 1 )); then
        __sandbox_offer "${__SANDBOX_VERBS_SERVICES[@]}"
        return 0
    fi

    local verb="${COMP_WORDS[1]}"

    # Word 2: service or port-forward sub-verb.
    if (( COMP_CWORD == 2 )); then
        case "$verb" in
            port-forward)
                __sandbox_offer "${__SANDBOX_PORTFORWARD_VERBS[@]}"
                return 0
                ;;
            start|stop|restart|status|repair|update|install|uninstall)
                __sandbox_offer_filtered_services
                return 0
                ;;
        esac
        return 0
    fi

    # Word 3+ for port-forward
    if [[ "$verb" == "port-forward" ]]; then
        local sub="${COMP_WORDS[2]:-}"
        case "$sub" in
            teardown)
                if (( COMP_CWORD == 3 )); then
                    local cands
                    cands="$(_sandbox_complete_portforward_ports)"
                    if [[ -z "$cands" ]]; then
                        COMPREPLY=()
                    else
                        COMPREPLY=( $(compgen -W "--all $cands" -- "$cur") )
                    fi
                    return 0
                fi
                ;;
            setup)
                if (( COMP_CWORD == 4 )); then
                    __sandbox_offer --target
                    return 0
                fi
                ;;
        esac
        return 0
    fi

    # Word 3+ for other verbs: scope flags + project names if we just consumed
    # a --projects / --project token.
    __sandbox_offer "${__SANDBOX_FLAGS_SERVICES[@]}"
    return 0
}

complete -F _sandbox_services manage-services.sh sandbox-services
