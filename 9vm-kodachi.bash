# terminal9-reload-on-install
# Terminal9 9vm-kodachi 1.7.1 — install the bundle with encrypted Terminal9 VM workspaces.
_9vm_kodachi_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || return 1

# The host prints the launcher filename after sourcing us. Display setup once
# after that receipt, using Terminal9's existing prompt hook convention.
_9vm_kodachi_setup_once() {
    local index
    for index in "${!PROMPT_COMMAND[@]}"; do
        if [[ ${PROMPT_COMMAND[index]} == _9vm_kodachi_setup_once ]]; then
            unset 'PROMPT_COMMAND[index]'
        fi
    done
    printf '%s\n' "$_9vm_kodachi_setup_text"
    unset _9vm_kodachi_setup_text
}

# Terminal9 3.1 sources its installed copy while plugin's source_file is in scope.
_9vm_kodachi_install_bundle() {
    local root
    root=$(cd -- "$(dirname -- "$1")" && pwd -P) || return 1
    if [[ ! -f $root/9vm-kodachi.py || ! -f $root/9vm-kodachi-agreement.txt ]]; then
        printf '9vm-kodachi: install from the complete plugin directory.\n' >&2
        return 1
    fi
    if [[ ! -f $root/9vm-kodachi.so ]]; then
        make -C "$root" 9vm-kodachi.so || return 1
    fi
    local setup
    setup=$(/usr/bin/python3 -I "$root/9vm-kodachi.py" plugin-install) || return 1
    _9vm_kodachi_write_cleanup_manifest || return 1
    if [[ -n $setup ]]; then
        if [[ $- == *i* ]]; then
            _9vm_kodachi_setup_text=$setup
            PROMPT_COMMAND+=('_9vm_kodachi_setup_once')
        else
            printf '%s\n' "$setup"
        fi
    fi
}

_9vm_kodachi_write_cleanup_manifest() {
    local plugin_dir=${XDG_CONFIG_HOME:-$HOME/.config}/terminal9/plugins
    local manifest=$plugin_dir/9vm-kodachi.bash.manifest temporary
    [[ -d $plugin_dir && ! -L $plugin_dir ]] || return 0
    if [[ -e $manifest && ( ! -f $manifest || ! -w $manifest ||
          -L $manifest || -d $manifest ) ]]; then
        printf '9vm-kodachi: unsafe plugin cleanup manifest path: %s\n' \
            "$manifest" >&2
        return 1
    fi
    temporary=$(mktemp "$plugin_dir/.9vm-kodachi-cleanup.XXXXXX") || return 1
    {
        printf 'terminal9-plugin-cleanup-v1\n'
        printf '# version 1.7.1\n'
        printf 'file 9vm-kodachi.so\n'
        printf 'file 9vm-kodachi-agreement.txt\n'
        printf 'file 9vm-kodachi.py\n'
        printf 'data 9vm-kodachi\n'
    } > "$temporary" &&
        mv -f -- "$temporary" "$manifest" || {
            rm -f -- "$temporary"
            printf '9vm-kodachi: could not register the plugin cleanup manifest.\n' >&2
            return 1
        }
}

if [[ ${FUNCNAME[1]-} == plugin && -n ${source_file-} ]]; then
    _9vm_kodachi_install_bundle "$source_file" || return 1
elif [[ ! -f $_9vm_kodachi_dir/9vm-kodachi.py || ! -f $_9vm_kodachi_dir/9vm-kodachi.so ||
        ! -f $_9vm_kodachi_dir/9vm-kodachi-agreement.txt ]]; then
    printf '9vm-kodachi: incomplete installation. Reinstall with plugin from the full bundle.\n' >&2
    return 1
fi

9vm-kodachi() {
    local root=$_9vm_kodachi_dir
    if [[ ! -f $root/9vm-kodachi.py || ! -f $root/9vm-kodachi.so ||
          ! -f $root/9vm-kodachi-agreement.txt ]]; then
        printf '9vm-kodachi: incomplete bundle. Run make install in the plugin source folder.\n' >&2
        return 1
    fi
    case "$#:${1-}" in
        0:|1:gui)
            /usr/bin/sudo -p 'Terminal9: run 9vm-kodachi (sudo password): ' -v || return 1 ;;
    esac
    case "$#:${1-}" in
        0:) /usr/bin/python3 -I "$root/9vm-kodachi.py" headless ;;
        1:gui) /usr/bin/python3 -I "$root/9vm-kodachi.py" gui ;;
        1:--version|1:-V) printf 'Kodachi VM 1.7.1\n' ;;
        *) printf 'Usage: 9vm-kodachi [gui]\n  e.g. 9vm-kodachi        # serial console\n       9vm-kodachi gui    # graphical XFCE desktop\n' >&2; return 2 ;;
    esac
}

9vm-koadachi() { 9vm-kodachi "$@"; }
9vmsave() { command terminal9 9cmd 9save "$@"; }
