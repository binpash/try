_try() {
    local i cur prev opts cmds
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"
    cmd=""
    opts=""

    for i in ${COMP_WORDS[@]}
    do
        case "${i}" in
            (try) cmd="try";;

            (*) ;;
        esac
    done

    case "${cmd}" in
        (try)
            # scripts/check_completions.sh checks this list against try's getopts
            opts="-n -y -v -h -x -E -I -i -t -N -U -L summary commit explore"
            if [[ ${cur} == -* || ${COMP_CWORD} -eq 1 ]]
            then
                COMPREPLY=( $(compgen -W "${opts}" -- "${cur}") )
                return 0
            fi
            case "${prev}" in
                (-E|-I)
                    # patterns: nothing sensible to offer
                    COMPREPLY=()
                    return 0;;
                (-i|-t)
                    COMPREPLY=($(compgen -f "${cur}"))
                    return 0;;
                (-L|-N)
                    COMPREPLY=($(compgen -d "${cur}"))
                    return 0;;
                (-U)
                    COMPREPLY=($(compgen -c "${cur}"))
                    return 0;;
                (commit|summary|explore)
                    COMPREPLY=($(compgen -d "${cur}"))
                    return 0;;
                (*)
                    COMPREPLY=();;
            esac
            COMPREPLY=( $(compgen -W "${opts}" -- "${cur}") )
            return 0;;
    esac
}

complete -F _try -o bashdefault -o default try
