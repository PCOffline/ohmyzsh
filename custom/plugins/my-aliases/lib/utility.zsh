[[ -z $CLAUDECODE ]] && alias cd="z"
alias nug="npm update -g"
alias c="clear"
alias ncui="npm-check-updates --format group --interactive"
alias upciu="npx update-browserslist-db@latest"

alias copy=_clipboard_copy

function _clipboard_copy() {
  if [[ "$OSTYPE" == darwin* ]] && command -v pbcopy &>/dev/null; then
    pbcopy
  elif [[ -n "$WAYLAND_DISPLAY" ]] && command -v wl-copy &>/dev/null; then
    wl-copy
  elif command -v xclip &>/dev/null; then
    xclip -selection clipboard
  elif command -v xsel &>/dev/null; then
    xsel --clipboard --input
  elif command -v clip.exe &>/dev/null; then
    clip.exe
  else
    return 1
  fi
}

function _open_url() {
  if [[ "$OSTYPE" == darwin* ]] && command -v open &>/dev/null; then
    open "$@"
  elif command -v xdg-open &>/dev/null; then
    xdg-open "$@"
  elif command -v wslview &>/dev/null; then
    wslview "$@"
  elif command -v explorer.exe &>/dev/null; then
    explorer.exe "$@"
  else
    echo "Error: no supported 'open' command found (install xdg-utils on Linux)" >&2
    return 1
  fi
}

function watch2() {
    @doc "Repeatedly run a command at a given interval" "[-n interval] <command>"
    @needs 1 "$@" || return

    IN=1
    case $1 in
        -n)
            IN=$2
            shift 2
        ;;
    esac
    printf '\033c' # clear
    CM="$*"
    LEFT="$(printf 'Every %.1f: %s' $IN $CM)"
    ((PAD = COLUMNS - ${#LEFT}))
    while :; do
        DT=$(date)
        local a=$(eval "$CM")
        printf '\033c'
        printf "$LEFT%${PAD}s\n" "$HOST $(date)"
        echo $a
        sleep $IN
    done
}

function p() {
    @doc "Format staged JS/TS files using Prettier"
    @needs 0 "$@" || return
    @git || return

    local staged=$(git staged)

    if [[ "$staged" == "" ]]; then
        return 1
    fi

    local filtered=$(git staged | grep -E '\.([jt]s|[jt]sx)$' | sed 's|^|../|')
    yarn prettier --affected --write $filtered
}

function sfmt() {
    @doc "Format files in a directory using Prettier" "[dir]"
    @needs 0 "$@" || return

    local dir=${1:-.}
    yarn prettier --write $dir
}

function fal() {
    @doc "Find aliases (by name or expansion) and functions (by name or @doc) matching a case-insensitive regex. -a: aliases only, -f: functions only, -p: include _private/@helper functions" "[-a|-f] [-p] <pattern>"
    @needs 1 "$@" || return

    local want_aliases=1 want_functions=1 want_private=0
    while [[ $1 == -* ]]; do
        case $1 in
            -a) want_functions=0 ;;
            -f) want_aliases=0 ;;
            -p) want_private=1 ;;
            --) shift; break ;;
            *)  _fn_err "unknown option: $1"; return 1 ;;
        esac
        shift
    done

    if (( $# < 1 )); then
        _fn_err "missing <pattern>"
        return 1
    fi

    setopt local_options no_case_match
    local pattern=$1 name value desc
    local -a rows

    # Aliases (regular and global): match on name or expansion
    if (( want_aliases )); then
        for name in ${(ok)aliases}; do
            value=${aliases[$name]}
            [[ $name =~ $pattern || $value =~ $pattern ]] || continue
            rows+=("alias"$'\0'"$name"$'\0'"$value")
        done
        for name in ${(ok)galiases}; do
            value=${galiases[$name]}
            [[ $name =~ $pattern || $value =~ $pattern ]] || continue
            rows+=("galias"$'\0'"$name"$'\0'"$value")
        done
    fi

    # Functions: match on name or @doc description; skip _private/@helper ones unless -p
    if (( want_functions )); then
        for name in ${(ok)functions}; do
            (( want_private )) || [[ $name != [_@]* ]] || continue
            desc=""
            [[ ${functions[$name]} =~ '@doc "([^"]*)"' ]] && desc=$match[1]
            [[ $name =~ $pattern || $desc =~ $pattern ]] || continue
            rows+=("func"$'\0'"$name"$'\0'"$desc")
        done
    fi

    (( ${#rows} )) || return 1

    # Align the name column
    local row width=0
    local -a parts
    for row in $rows; do
        parts=("${(@0)row}")
        (( ${#parts[2]} > width )) && width=${#parts[2]}
    done

    for row in $rows; do
        parts=("${(@0)row}")
        printf "${_FN_DIM}%-6s${_FN_RESET} ${_FN_CYAN}%-${width}s${_FN_RESET}  %s\n" \
            "${parts[1]}" "${parts[2]}" "${parts[3]}"
    done
}

function validate_hash() {
    @doc "Validate a file's SHA-256 checksum against an expected hash" "<file> <expected_sha256>"
    @needs 2 "$@" || return

    local file=$1
    local hash=$2

    @file "$file" || return

    if [[ $(sha256sum "$file" | awk '{print $1}') != "$hash" ]]; then
        _fn_err "hash mismatch: $file"
        return 1
    fi

    return 0
}

function portkill() {
  @doc "Kills all processes that occupy a specified port"
  @needs 1 "$@" || return

  local port=$1

  lsof -ti :$port | xargs kill
}
