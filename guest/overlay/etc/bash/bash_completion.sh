# Дополнение по Tab подгружается при первом нажатии: под эмуляцией bash-completion
# читается несколько секунд и задерживал бы каждый вход в терминал.
if [ -n "$BASH_VERSION" ] && [ -z "$BASH_COMPLETION_VERSINFO" ] && [ -r /usr/share/bash-completion/bash_completion ]; then
    __jiterm_completion() {
        complete -r -D 2>/dev/null
        unset -f __jiterm_completion
        . /usr/share/bash-completion/bash_completion && return 124
    }
    complete -D -F __jiterm_completion -o bashdefault -o default
fi
