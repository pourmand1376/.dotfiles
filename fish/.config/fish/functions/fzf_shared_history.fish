function fzf_shared_history --description 'Search shared history without merging it into arrow-key history'
    set -f history_session fish
    if set --query fish_history
        set history_session "$fish_history"
    end
    if not set --query fzf_history_time_format
        set -f fzf_history_time_format "%m-%d %H:%M:%S"
    end
    set -f history_args --null --show-time="$fzf_history_time_format │ "
    set -f time_prefix_regex '^.*? │ '
    set -f fish_command (status fish-path)

    set -f commands_selected (
        begin
            if test -n "$fish_private_mode"; or test -z "$history_session"
                builtin history $history_args
            else
                # A fresh reader sees other tabs without changing this shell's history.
                builtin history save; and command $fish_command --no-config -c \
                    'set -g fish_history $argv[1]; builtin history $argv[2..]' \
                    -- "$history_session" $history_args
            end
        end |
        _fzf_wrapper --read0 \
            --print0 \
            --multi \
            --scheme=history \
            --prompt="History> " \
            --query=(commandline) \
            --preview="string replace --regex '$time_prefix_regex' '' -- {} | fish_indent --ansi" \
            --preview-window="bottom:3:wrap" \
            $fzf_history_opts |
        string split0 |
        string replace --regex $time_prefix_regex ''
    )

    if test $status -eq 0
        commandline --replace -- $commands_selected
    end
    commandline --function repaint
end
