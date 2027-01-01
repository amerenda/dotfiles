# Us
# colors in coreutils utilities output
alias grep='grep --color=auto'
alias diff='diff --color=auto'

# ls aliases
alias ll='exa -laa'
alias la='exa -a'
alias l='exa'
alias l.='ls -d .*'
alias lr='exa -laar'
alias lt='exa -laas=date'

# Aliases to protect against overwriting
alias cp='cp -i'
alias mv='mv -i'

# Misc aliases
alias mkdir="mkdir -pv"
alias ssh="ssh -A"
alias myip="curl -s http://ipecho.net/plain; echo"
alias clip="xclip -selection clipboard"
alias tkill="tmux kill-session"
alias fsize="du -sh ./* | sort -h"
alias dotsize="du -sh ./.* | sort -h"

# Python aliases
alias ip3='ipython'

alias b2="backblaze-b2"

# Git aliases
alias subup="git submodule foreach git pull origin master"
alias gamend="git commit --amend"
#alias pushup="git push --set-upstream origin $(git rev-parse --abbrev-ref HEAD)"
alias wow="git add -A"
alias such="git"
alias very="git"


## Security aliases
# gpg aliases
alias encrypt='gpg --encrypt --armor --recipient 0xC0368B9FDB8E23F0'
alias decrypt='gpg --decrypt --armor'
alias sign='gpg --armor --clearsign --default-key 0xB056FF8F5A307876'
alias svim='VIM_PRIVATE=1 vim'

# Work aliases
alias glist="gcloud compute instances list"
alias glistdp="gcloud compute instances list --filter='labels.goog-dataproc-cluster-name:*'"
alias gfilter="gcloud compute instances list --filter="
alias gcloud_ssh_update="gcloud compute config-ssh --ssh-config-file=/Users/alexm/.ssh/config.d/gcloud_instances"
#alias docker="podman"
alias python="python3"

# GKE Aliases
alias k="kubectl"
alias ktx="kubectx"
alias kns="kubens"



function man() {
    LESS_TERMCAP_md=$'\e[01;31m' \
    LESS_TERMCAP_me=$'\e[0m' \
    LESS_TERMCAP_se=$'\e[0m' \
    LESS_TERMCAP_so=$'\e[01;44;33m' \
    LESS_TERMCAP_ue=$'\e[0m' \
    LESS_TERMCAP_us=$'\e[01;32m' \
    command man "$@"
}


function sslinfo()

{
    if [[ "${1}" == "" ]]; then
        echo "Please specify the hostname to check"
    else
        echo | openssl s_client -showcerts -servername ${1} -connect ${1}:443 2>/dev/null | openssl x509 -inform pem -noout -text
    fi
}


function promq()
{
    echo ${1}
    if [[ "${1}" == "" ]]; then
        echo "please specify a prometheus query"
    else
        http "http://thanos.moove.co.in:9090/api/v1/query?query=${1}"
    fi
}


function dfu() {
    (
        cd ~/.dotfiles && git pullff && ./install -q
    )
}


function mcd() {
    mkdir "${1}" && cd "${1}"
}


function up()
{
    local cdir="$(pwd)"
    if [[ "${1}" == "" ]]; then
        cdir="$(dirname "${cdir}")"
    elif ! [[ "${1}" =~ ^[0-9]+$ ]]; then
        echo "Error: argument must be a number"
    elif ! [[ "${1}" -gt "0" ]]; then
        echo "Error: argument must be positive"
    else
        for i in {1..${1}}; do
            local ncdir="$(dirname "${cdir}")"
            if [[ "${cdir}" == "${ncdir}" ]]; then
                break
            else
                cdir="${ncdir}"
            fi
        done
    fi
    cd "${cdir}"
}


# Check if a file contains non-ascii characters
function nonascii() {
    LC_ALL=C grep -n '[^[:print:][:space:]]' ${1}
}


# Serve current directory
function serve() {
    ruby -run -e httpd . -p "${1:-8080}"
}

# Mirror a website
alias mirrorsite='wget -m -k -K -E -e robots=off'

# send a file somewhere
transfer() { if [ $# -eq 0 ]; then echo "No arguments specified. Usage:\necho transfer /tmp/test.md\ncat /tmp/test.md | transfer test.md"; return 1; fi
tmpfile=$( mktemp -t transferXXX ); if tty -s; then basefile=$(basename "$1" | sed -e 's/[^a-zA-Z0-9._-]/-/g'); curl --progress-bar --upload-file "$1" "https://transfer.sh/$basefile" >> $tmpfile; else curl --progress-bar --upload-file "-" "https://transfer.sh/$1" >> $tmpfile ; fi; cat $tmpfile; rm -f $tmpfile; }

# Send macos notification
function notify() {
  if [ $? -eq 0 ]; then
    osascript -e "display notification \"${1:-notify-command} has finished\" with title \"Your command is done!\""
  else
    osascript -e "display notification \"${1:-notify-command} has failed\" with title \"Your command failed\""
  fi
}


# Toggle NordVPN. Its firewall blocks Tailscale traffic, so a Tailscale exit node
# is turned off before connecting.
function nvpn(){
    if value=$(nordvpn status | grep Disconnected)
    then
        if tailscale status --json 2>/dev/null | jq -e '.ExitNodeStatus != null' >/dev/null
        then
            echo "Tailscale exit node Connected. Disconnecting now."
            tailscale set --exit-node= || return 1
            echo "Tailscale exit node Disconnected."
        fi
        echo "NordVPN Disconnected. Connecting now."
        nordvpn connect
    elif value=$(nordvpn status | grep Connected)
    then
        echo "NordVPN Connected. Disconnecting now."
        nordvpn disconnect
    fi
}

# Toggle a Tailscale exit node. The node is looked up on every call: any online
# peer tagged tag:k8s (the k3s Tailscale connectors) that offers an exit node.
# NordVPN is disconnected first, since its firewall blocks Tailscale traffic.
function tvpn(){
    local ts node try

    ts=$(tailscale status --json 2>/dev/null)
    if [[ -z "$ts" ]]; then
        echo "Can't reach tailscaled. Is the service running?" >&2
        return 1
    fi

    if [[ $(jq -r '.BackendState' <<< "$ts") == "Running" ]] &&
        jq -e '.ExitNodeStatus != null' <<< "$ts" >/dev/null; then
        echo "Tailscale exit node Connected. Disconnecting now."
        tailscale set --exit-node= || return 1
        echo "Tailscale exit node Disconnected."
        return
    fi

    if (( $+commands[nordvpn] )) && nordvpn status | grep -q 'Status: Connected'; then
        echo "NordVPN Connected. Disconnecting now."
        nordvpn disconnect || return 1
    fi

    if [[ $(jq -r '.BackendState' <<< "$ts") != "Running" ]]; then
        echo "Tailscale Disconnected. Connecting now."
        tailscale up || return 1
    else
        echo "Tailscale exit node Disconnected. Connecting now."
    fi

    # Right after connecting, peers can take a few seconds to show as online
    for try in {1..10}; do
        node=$(tailscale status --json 2>/dev/null | jq -r '
            [.Peer[]? | select(.ExitNodeOption and .Online
                and ((.Tags // []) | index("tag:k8s")))]
            | sort_by(.DNSName) | .[0] // empty
            | "\(.TailscaleIPs[0]) \(.DNSName | split(".")[0])"')
        [[ -n "$node" ]] && break
        sleep 1
    done
    if [[ -z "$node" ]]; then
        echo "No online k3s exit node found." >&2
        return 1
    fi

    tailscale set --exit-node="${node%% *}" || return 1
    echo "Tailscale exit node Connected: ${node#* }"
}

function de() {
    if [[ $(direnv status 2>/dev/null | grep 'Found RC allowed' | awk '{ print $4 }') == "true" ]]; then
        echo "direnv is active."
        echo "Deactivating"
        direnv deny
    elif [[ $(direnv status 2>/dev/null | grep 'Found RC allowed' | awk '{ print $4 }') == "false" ]]; then
        echo "direnv is not active."
        echo "Activating"
        direnv allow
    else
        echo "Unable to determine direnv status."
    fi
}

function tfdebug() {
    if [ $# -eq 0 ]; then
        echo "No argument specified."
        echo "Usage:"
        echo "enable: enables terraform debug output"
        echo "disable: disables terraform debug output"
    elif [ "$1" != "enable" ] && [ "$1" != "disable" ]; then
        echo "Incorrect argument specified."
        echo "Usage:"
        echo "enable: enables terraform debug output"
        echo "disable: disables terraform debug output"
    fi

    if [ "$1" = "disable" ]; then
        echo "Disabling Terraform debug log mode"
        unset TF_LOG
    elif [ "$1" = "enable" ]; then
        echo "Setting Terraform to debug log mode"
        echo "logs can be found: $HOME/tmp/terraform-debug.log"
        export TF_LOG=DEBUG
    fi
}



function tfws() {
  unset TF_CLI_ARGS
  terraform workspace select "$@"
  direnv allow
}

ksu() {
  if [ -z "${1:-}" ]; then
    echo "usage: kes <externalsecret> [namespace]" >&2
    return 1
  fi
  local name="$1"
  local ns="${2:-$(kubectl config view --minify -o jsonpath='{..namespace}')}"
  ns="${ns:-default}"
  kubectl -n "$ns" annotate externalsecret "$name" "force-sync=$(date +%s)" --overwrite \
    && kubectl -n "$ns" get externalsecret "$name"
}
alias kes="ksu"

# Run VS Code, or VSCodium if that's what is installed
function _vscode() {
  if (( $+commands[code] )); then
    command code "$@"
  elif (( $+commands[codium] )); then
    command codium "$@"
  else
    echo "neither code nor codium is installed" >&2
    return 1
  fi
}

# Open the root of the current git repo in VS Code
function v() {
  local root
  root="$(git rev-parse --show-toplevel)" || return 1
  _vscode "$root"
}

# Open a list of folders together in one VS Code window
function ovd() {
  if [ $# -eq 0 ]; then
    echo "usage: ovd <folder> [folder...]" >&2
    return 1
  fi
  local dir
  for dir in "$@"; do
    if [ ! -d "$dir" ]; then
      echo "ovd: not a folder: $dir" >&2
      return 1
    fi
  done
  _vscode "${@:A}"
}

# Set the laptop's max charge: charge [20-100], default 80. Lasts until reboot.
# /etc/udev/rules.d/99-battery-threshold.rules sets 75/80 again on every battery
# event, so other limits need a rule that sorts after it. /run is cleared at boot.
function charge() {
  local limit="${1:-80}" bat=/sys/class/power_supply/BAT0
  local rule=/run/udev/rules.d/99-charge-limit.rules
  if [[ $# -gt 1 || "$limit" != <20-100> ]]; then
    echo "usage: charge [20-100]  (default 80)" >&2
    return 1
  fi
  if [[ ! -e $bat/charge_control_end_threshold ]]; then
    echo "charge: this machine has no charge limit control" >&2
    return 1
  fi

  limit=$((10#$limit))
  # Start may never be above end, so going up from 75/80 has to write end first
  local start=$((limit - 5))
  local -a set=("ATTR{charge_control_start_threshold}=\"$start\"" "ATTR{charge_control_end_threshold}=\"$limit\"")
  (( limit > 80 )) && set=("${(@Oa)set}")

  sudo mkdir -p ${rule:h} || return 1
  print -r -- "SUBSYSTEM==\"power_supply\", KERNEL==\"BAT0\", ${(j:, :)set}" |
    sudo tee $rule >/dev/null || return 1
  sudo udevadm control --reload &&
    sudo udevadm trigger --settle --action=change $bat || return 1

  local now="$(<$bat/charge_control_start_threshold)/$(<$bat/charge_control_end_threshold)"
  if [[ "$now" != "$start/$limit" ]]; then
    echo "charge: wanted $start/$limit, but the battery reports $now" >&2
    return 1
  fi
  echo "Charge limit: $limit% (resumes below $start%). Battery: $(<$bat/capacity)%, $(<$bat/status)."
}
