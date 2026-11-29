function load_env_file --description 'Import exports from a trusted Bash startup file'
    test -f "$argv[1]"; or return 0
    set -l before (command /usr/bin/env -0 | string split0)
    # Bash handles quoting and substitution; keep its stdout out of the environment stream.
    set -l after (command /usr/bin/env -u BASH_ENV /bin/bash --noprofile --norc -c \
        'source "$1" >&2; exec /usr/bin/env -0' bash "$argv[1]" </dev/null | string split0)
    or return 1
    for entry in $after
        contains -- "$entry" $before; and continue
        set -l assignment (string split -m1 = -- "$entry")
        set -l name $assignment[1]
        string match -qr '^[A-Za-z_][A-Za-z0-9_]*$' -- "$name"; or continue
        switch $name
            case _ PWD OLDPWD SHLVL
                continue
        end
        set -gx "$name" "$assignment[2]"
    end
end
