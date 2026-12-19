# shellcheck shell=bash
# sandbox-devcontainer.bash — bash/zsh completion for manage-devcontainer.sh,
# sandbox-devcontainer, and the .devcontainer/manage-devcontainer.sh symlink.
#
# Plan reference: plans/plan-script-rewrite-phase-6-shell-completion.md §7
# (`manage-devcontainer.sh`).

if [[ -z "${__SANDBOX_LIB_COMPLETION_LOADED:-}" ]]; then
    __sandbox_self="${BASH_SOURCE[0]:-${(%):-%N}}"
    __sandbox_dir="$(cd "$(dirname "$__sandbox_self")" && pwd)"
    # shellcheck disable=SC1091
    source "$__sandbox_dir/sandbox-lib-completion.bash"
fi

_sandbox_devcontainer() {
    COMPREPLY=()
    local cur="${COMP_WORDS[COMP_CWORD]:-}"
    local prev="${COMP_WORDS[COMP_CWORD-1]:-}"

    # Worktree vs host scope decides the allowed flag set.
    local -a flags_allowed
    if __sandbox_invocation_is_worktree; then
        flags_allowed=( "${__SANDBOX_FLAGS_DEVCONTAINER_WORKTREE[@]}" )
    else
        flags_allowed=( "${__SANDBOX_FLAGS_DEVCONTAINER_HOST[@]}" )
    fi

    # Flag-value completion.
    case "$prev" in
        --project|--projects|--worktree)
            if ! __sandbox_invocation_is_worktree; then
                local cands
                cands="$(_sandbox_complete_project_name "$cur")"
                COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
            fi
            return 0
            ;;
        --push|--fetch)
            local cands
            cands="$(_sandbox_complete_branch "$cur")"
            COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
            return 0
            ;;
    esac

    if __sandbox_cur_is_flag; then
        __sandbox_offer "${flags_allowed[@]}"
        return 0
    fi

    # Word 1: verb.
    if (( COMP_CWORD == 1 )); then
        __sandbox_offer "${__SANDBOX_VERBS_DEVCONTAINER[@]}"
        return 0
    fi

    local verb="${COMP_WORDS[1]}"

    # Word 2: component.  add/remove/refresh only support `firewall`.
    if (( COMP_CWORD == 2 )); then
        case "$verb" in
            add|remove|refresh)
                __sandbox_offer firewall
                ;;
            *)
                __sandbox_offer "${__SANDBOX_COMPONENTS[@]}"
                ;;
        esac
        return 0
    fi

    local component="${COMP_WORDS[2]:-}"

    # Word 3+: dispatch on (verb, component).
    case "$verb $component" in
        "remove firewall")
            local cands
            cands="$(_sandbox_complete_domain "$cur")"
            COMPREPLY=( $(compgen -W "$cands" -- "$cur") )
            return 0
            ;;
        "add firewall")
            # New domain — no suggestions.
            COMPREPLY=()
            return 0
            ;;
    esac

    # git-remotes: --push / --fetch are common; offer those flags as helpers.
    if [[ "$component" == "git-remotes" ]]; then
        case "$verb" in
            install|update|uninstall|status)
                local -a extra=()
                local f
                for f in "${flags_allowed[@]}"; do extra+=("$f"); done
                __sandbox_offer "${extra[@]}"
                return 0
                ;;
        esac
    fi

    # Default: scope flags only.
    __sandbox_offer "${flags_allowed[@]}"
    return 0
}

complete -F _sandbox_devcontainer manage-devcontainer.sh sandbox-devcontainer
