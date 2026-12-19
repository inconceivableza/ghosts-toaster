# shellcheck shell=bash
# sandbox-emulator.bash — bash/zsh completion for manage-emulator.sh,
# sandbox-emulator, manage-android, sandbox-android, manage-ios, sandbox-ios.
#
# Plan reference: plans/plan-script-rewrite-phase-6-shell-completion.md §7
# (`manage-emulator.sh`).

if [[ -z "${__SANDBOX_LIB_COMPLETION_LOADED:-}" ]]; then
    __sandbox_self="${BASH_SOURCE[0]:-${(%):-%N}}"
    __sandbox_dir="$(cd "$(dirname "$__sandbox_self")" && pwd)"
    # shellcheck disable=SC1091
    source "$__sandbox_dir/sandbox-lib-completion.bash"
fi

# Determine the implicit platform from argv[0] (`manage-android`, etc.) or
# from any --android/--ios flag on the line.  Echoes "android", "ios", or
# "unset".
__sandbox_emulator_platform() {
    local cmd="${COMP_WORDS[0]:-}"
    case "$cmd" in
        *manage-android*|*sandbox-android*) printf 'android\n'; return 0 ;;
        *manage-ios*|*sandbox-ios*)         printf 'ios\n';     return 0 ;;
    esac
    if __sandbox_has_flag --android; then printf 'android\n'; return 0; fi
    if __sandbox_has_flag --ios;     then printf 'ios\n';     return 0; fi
    printf 'unset\n'
}

# Echo the first non-flag word index strictly after a --android/--ios marker
# (or 1 if no marker present).  Used to find "word 1 in the verb space".
__sandbox_emulator_verb_index() {
    local i
    for (( i=1; i<${#COMP_WORDS[@]}; i++ )); do
        case "${COMP_WORDS[$i]}" in
            --android|--ios) continue ;;
            -*) continue ;;
            *) printf '%d\n' "$i"; return 0 ;;
        esac
    done
    return 1
}

_sandbox_emulator() {
    COMPREPLY=()
    local cur="${COMP_WORDS[COMP_CWORD]:-}"
    local prev="${COMP_WORDS[COMP_CWORD-1]:-}"
    local platform
    platform="$(__sandbox_emulator_platform)"

    # Flag-value completion.
    case "$prev" in
        --workspace|--scheme|--only-testing|--target)
            return 0
            ;;
    esac

    if __sandbox_cur_is_flag; then
        # Offer the platform flags as long as none has been set yet.
        local -a flags=( --help )
        case "$platform" in
            unset) flags+=( --android --ios ) ;;
            android) flags+=( --android --no-wda --windowed ) ;;
            ios)   flags+=( --ios --no-wda ) ;;
        esac
        __sandbox_offer "${flags[@]}"
        return 0
    fi

    # Compute the verb index (first non-flag word) and the verb itself.
    local verb_idx verb=""
    if verb_idx="$(__sandbox_emulator_verb_index)"; then
        verb="${COMP_WORDS[$verb_idx]:-}"
    fi

    # Cursor on word 1 / verb position?
    if [[ -z "$verb" || "$COMP_CWORD" -le "$verb_idx" ]]; then
        # We're either offering platform flag or the first verb.
        case "$platform" in
            android) __sandbox_offer "${__SANDBOX_VERBS_ANDROID[@]}" ;;
            ios)     __sandbox_offer "${__SANDBOX_VERBS_IOS[@]}" ;;
            unset)
                # Offer platform-neutral verbs + platform flags.
                __sandbox_offer "${__SANDBOX_VERBS_EMULATOR_NEUTRAL[@]}" --android --ios
                ;;
        esac
        return 0
    fi

    # Cursor past the verb — dispatch on (platform, verb).
    local rel=$(( COMP_CWORD - verb_idx ))

    # platform=unset but verb is platform-only → nudge with --ios.
    if [[ "$platform" == "unset" ]]; then
        case "$verb" in
            wda|test|set|get|snapshot|create|list|build|upgrade)
                # Suggest --ios (the most common case) and --android.
                __sandbox_offer --ios --android
                return 0
                ;;
        esac
    fi

    # appium sub-verbs (platform-neutral verb).
    if [[ "$verb" == "appium" ]]; then
        if (( rel == 1 )); then
            __sandbox_offer "${__SANDBOX_APPIUM_VERBS[@]}"
            return 0
        fi
        return 0
    fi

    # `install` only supports `firewall`.
    if [[ "$verb" == "install" ]]; then
        if (( rel == 1 )); then
            __sandbox_offer firewall
            return 0
        fi
        return 0
    fi

    case "$platform" in
        android)
            case "$verb" in
                start|stop|status|snapshot|create)
                    if (( rel == 1 )); then
                        local cands
                        cands="$(_sandbox_complete_avd "$cur")"
                        local merged="${__SANDBOX_DEVICE_TYPES[*]} $cands"
                        COMPREPLY=( $(compgen -W "$merged" -- "$cur") )
                        return 0
                    fi
                    ;;
                set|get)
                    if (( rel == 1 )); then
                        __sandbox_offer device vnc-port
                        return 0
                    fi
                    if (( rel == 2 )); then
                        __sandbox_offer "${__SANDBOX_DEVICE_TYPES[@]}"
                        return 0
                    fi
                    ;;
                list)
                    return 0
                    ;;
            esac
            ;;
        ios)
            case "$verb" in
                start|stop|status)
                    if (( rel == 1 )); then
                        local cands
                        cands="$(_sandbox_complete_ios_udid "$cur")"
                        local merged="${__SANDBOX_DEVICE_TYPES[*]} $cands"
                        COMPREPLY=( $(compgen -W "$merged" -- "$cur") )
                        return 0
                    fi
                    ;;
                wda)
                    if (( rel == 1 )); then
                        __sandbox_offer "${__SANDBOX_WDA_VERBS[@]}"
                        return 0
                    fi
                    if (( rel == 2 )); then
                        __sandbox_offer "${__SANDBOX_DEVICE_TYPES[@]}"
                        return 0
                    fi
                    ;;
                test)
                    if (( rel == 1 )); then
                        __sandbox_offer "${__SANDBOX_TEST_VERBS[@]}"
                        return 0
                    fi
                    ;;
                set|get)
                    if (( rel == 1 )); then
                        __sandbox_offer wda-port
                        return 0
                    fi
                    if (( rel == 2 )); then
                        __sandbox_offer "${__SANDBOX_DEVICE_TYPES[@]}"
                        return 0
                    fi
                    ;;
            esac
            ;;
    esac

    return 0
}

# Pre-pinned variants — call into _sandbox_emulator with --android / --ios
# injected as COMP_WORDS[1] when missing.
_sandbox_emulator_android() {
    if ! __sandbox_has_flag --android; then
        COMP_WORDS=("${COMP_WORDS[0]}" "--android" "${COMP_WORDS[@]:1}")
        COMP_CWORD=$(( COMP_CWORD + 1 ))
    fi
    _sandbox_emulator
}

_sandbox_emulator_ios() {
    if ! __sandbox_has_flag --ios; then
        COMP_WORDS=("${COMP_WORDS[0]}" "--ios" "${COMP_WORDS[@]:1}")
        COMP_CWORD=$(( COMP_CWORD + 1 ))
    fi
    _sandbox_emulator
}

complete -F _sandbox_emulator manage-emulator.sh sandbox-emulator
complete -F _sandbox_emulator_android manage-android sandbox-android
complete -F _sandbox_emulator_ios manage-ios sandbox-ios
