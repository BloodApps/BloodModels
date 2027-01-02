#!/usr/bin/env bash
# Builds the app BloodModels, sets up its data folder (default ~/bloodmodels) and creates the command
# `bloodmodels` and the entry in the application menu. Only in your own home folder: no sudo, no system
# packages, no Modal.
set -euo pipefail

[[ -n ${HOME:-} && $HOME == /* ]] || { echo "HOME is not set." >&2; exit 1; }

# The repo is the folder of this script, wherever it is called from.
repo=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
binary=$repo/dashboard/bloodmodels
bin_dir=$HOME/.local/bin
data_home=${XDG_DATA_HOME:-}
[[ $data_home == /* ]] || data_home=$HOME/.local/share
launcher=$bin_dir/bloodmodels
entry=$data_home/applications/bloodmodels.desktop
icon_source=$repo/assets/bloodmodels.svg
icon=$data_home/icons/hicolor/scalable/apps/bloodmodels.svg
# Written into the created files: only a file with this line is overwritten.
marker="# Created by install.sh (BloodModels)"
# The same line from versions that wrote it in German.
german_marker="# Erzeugt von install.sh (BloodModels)"
# The files of earlier versions (BloodCloud, before that Modal and Modell-Dashboard) are removed: each file and the
# line that shows it is ours. Those versions wrote these lines in German.
cloud_marker="# Erzeugt von install.sh (BloodCloud)"
app_marker="# Erzeugt von install.sh (Modal)"
first_marker="# Erzeugt von install.sh (Modell-Dashboard)"
cloud_launcher=$bin_dir/bloodcloud
old_launcher=$bin_dir/modal-app
first_launcher=$bin_dir/modell-dashboard
old_files=("$cloud_launcher" "$data_home/applications/bloodcloud.desktop"
    "$data_home/icons/hicolor/scalable/apps/bloodcloud.svg"
    "$old_launcher" "$data_home/applications/modal-app.desktop"
    "$data_home/icons/hicolor/scalable/apps/modal-app.svg"
    "$first_launcher" "$data_home/applications/modell-dashboard.desktop")

die() {
    printf '%s\n' "$1" >&2
    exit 1
}

for file in serve.py models.json dashboard/package.blood; do
    [[ -f $repo/$file ]] || die "$file is missing in $repo. install.sh has to be in the repo."
done

# ---- Requirements ----

missing=0
need() {
    printf 'Missing: %s\n         %s\n' "$1" "$2" >&2
    missing=1
}

blood=$HOME/.blood/bin/blood
[[ -x $blood ]] || need "Blood (expected in ~/.blood/bin)" \
    "Installer: https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.sh (download it, read it, then run 'sh install.sh')"

cc=${BLOOD_CC:-clang}
if ! command -v "$cc" >/dev/null 2>&1; then
    need "Clang 16 or newer" "sudo pacman -S clang"
    cc=
fi

# Without Clang only the usual place can be checked.
wgpu=/usr/lib/libwgpu_native.so
[[ -z $cc ]] || wgpu=$("$cc" -print-file-name=libwgpu_native.so)
[[ -e $wgpu ]] || need "wgpu-native" "paru -S wgpu-native"

# The app looks for modal in PATH and then in ~/.local/bin.
command -v modal >/dev/null 2>&1 || [[ -x $bin_dir/modal ]] ||
    need "Modal CLI" "uv tool install modal   (or: pipx install modal), then sign in with: modal setup"

# The app itself does not need curl. Blood downloads AWS-LC, the TLS of the app, with it while building.
command -v curl >/dev/null 2>&1 || need "curl (for building only)" "sudo pacman -S curl"

command -v secret-tool >/dev/null 2>&1 ||
    echo "Note (optional): secret-tool is missing, so the API key is saved in a file. To add it: sudo pacman -S libsecret"

if ((missing)); then
    die "Nothing was installed. Install what is missing and run ./install.sh again."
fi

# ---- Check the targets (before anything is changed) ----

# Whether a file has one of the given lines: it comes from install.sh and may be overwritten.
ours() {
    local file=$1 line
    shift
    for line; do
        ! grep -qxF -- "$line" "$file" 2>/dev/null || return 0
    done
    return 1
}

for file in "$launcher" "$entry"; do
    if [[ -e $file || -L $file ]] && ! ours "$file" "$marker" "$german_marker"; then
        die "$file exists already and does not come from install.sh. Move it away first."
    fi
done
# In the SVG file the marker is inside an XML comment.
if [[ -f $icon_source && ( -e $icon || -L $icon ) ]] &&
    ! grep -qF -e "$marker" -e "$german_marker" "$icon" 2>/dev/null && ! cmp -s -- "$icon_source" "$icon"; then
    die "$icon exists already and does not come from install.sh. Move it away first."
fi

# Data folder: the variable, else the one chosen at the last installation, else an existing ~/modal
# of an earlier version, else ~/bloodmodels.
data=${DASHBOARD_PROJECT_DIR:-}
chosen() { sed -nE '/^# (Data folder|Datenordner): /{s///p;q;}' "$1"; }
if [[ -z $data && -f $launcher ]] && ours "$launcher" "$marker" "$german_marker"; then
    data=$(chosen "$launcher")
fi
if [[ -z $data && -f $cloud_launcher ]] && ours "$cloud_launcher" "$cloud_marker"; then
    data=$(chosen "$cloud_launcher")
fi
if [[ -z $data && -f $old_launcher ]] && ours "$old_launcher" "$app_marker"; then
    data=$(chosen "$old_launcher")
fi
if [[ -z $data ]]; then
    data=$HOME/bloodmodels
    [[ ! -f $HOME/modal/models.json ]] || data=$HOME/modal
    # The folder of the BloodCloud version takes precedence.
    [[ ! -f $HOME/bloodcloud/models.json ]] || data=$HOME/bloodcloud
fi
[[ $data == /* ]] || die "DASHBOARD_PROJECT_DIR must be an absolute path, not '$data'."
[[ $data != *$'\n'* ]] || die "The path of the data folder must not contain a line break."
while [[ $data == */ && $data != / ]]; do data=${data%/}; done
resolved=$(readlink -m -- "$data")
if [[ $resolved == "$repo" || $resolved == "$repo"/* ]]; then
    die "The data folder $data is the repo ($repo) or inside it. Choose another one with DASHBOARD_PROJECT_DIR=/other/folder ./install.sh."
fi
[[ ! -e $data || -d $data ]] || die "$data is not a folder."
# Another checkout or worktree of the repo is no data folder either.
[[ ! -f $data/install.sh || ! -f $data/dashboard/package.blood ]] ||
    die "The data folder $data is a checkout of the repo. Choose another one with DASHBOARD_PROJECT_DIR=/other/folder ./install.sh."

# Like the dashboard, this tells the serve.py of this app by these three places.
is_app_serve() {
    [[ -f $1 ]] && grep -qF 'modal.App(' "$1" && grep -qF '"models.json"' "$1" && grep -qF '"MODEL_ID"' "$1"
}

serve=$data/serve.py
backup=
if [[ -e $serve || -L $serve ]] && ! cmp -s -- "$repo/serve.py" "$serve"; then
    is_app_serve "$serve" ||
        die "$serve exists already and does not belong to this app. Move it away or choose another data folder."
    # An earlier backup is never overwritten: serve.py.bak, then .bak2, .bak3 and so on.
    backup=$serve.bak
    number=2
    while [[ -e $backup || -L $backup ]] && ! cmp -s -- "$serve" "$backup"; do
        backup=$serve.bak$number
        number=$((number + 1))
    done
fi
[[ ! -d $serve ]] || die "$serve is a folder."

# ---- Build ----

echo "Building the app (the first time takes a while) ..."
(
    cd -- "$repo/dashboard"
    # A computer that has never built the project lacks the packages otherwise.
    "$blood" pkg fetch
    "$blood" build -o bloodmodels
)
[[ -x $binary ]] || die "The build produced no program: $binary"

# ---- Install ----

# One word in single quotes for sh.
sh_quote() {
    local q="'\\''"
    printf "'%s'" "${1//\'/$q}"
}

# One word in the Exec line: first the rules for Exec, then those for values in .desktop files.
desktop_quote() {
    printf '%s' "$1" | sed -e 's/[\\"`$]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g' -e 's/^/"/' -e 's/$/"/'
}

mkdir -p -- "$data" "$bin_dir" "$data_home/applications"

# Write next to the target first, then rename: no half-written file is ever left.
tmp=
trap '[[ -z $tmp ]] || rm -f -- "$tmp"' EXIT
put() { # target mode; content from stdin
    tmp=$(mktemp "$1.XXXXXX")
    cat >"$tmp"
    chmod "$2" "$tmp"
    mv -f -- "$tmp" "$1"
    tmp=
}

# serve.py is part of the app and is updated; the present one is backed up first.
if [[ -n $backup && ! -e $backup ]]; then
    put "$backup" 644 <"$serve"
fi
put "$serve" 644 <"$repo/serve.py"

# models.json is yours: taken from the repo the first time only, never overwritten.
if [[ ! -e $data/models.json && ! -L $data/models.json ]]; then
    put "$data/models.json" 644 <"$repo/models.json"
fi

icon_name=utilities-system-monitor
if [[ -f $icon_source ]]; then
    mkdir -p -- "${icon%/*}"
    put "$icon" 644 < <(cat -- "$icon_source" && printf '\n<!--\n%s\n-->\n' "$marker")
    icon_name=bloodmodels
fi

put "$launcher" 755 <<EOF
#!/bin/sh
$marker
# Data folder: $data
project=$(sh_quote "$data")
program=$(sh_quote "$binary")
if [ ! -x "\$program" ]; then
    echo "The app is missing: \$program. Run ./install.sh in the repo." >&2
    exit 1
fi
export DASHBOARD_PROJECT_DIR="\${DASHBOARD_PROJECT_DIR:-\$project}"
exec "\$program" "\$@"
EOF

put "$entry" 644 <<EOF
$marker
[Desktop Entry]
Type=Application
Name=BloodModels
Comment=Control a language model on Modal and chat with it
Comment[de]=Sprachmodell auf Modal steuern und damit chatten
Exec=$(desktop_quote "$launcher")
Icon=$icon_name
Terminal=false
Categories=Development;
EOF

# Only now that the new files are there, remove those of the earlier version.
removed=()
# If the earlier command pointed at another folder, its models were not taken over.
old_project=
if [[ -f $first_launcher ]] && ours "$first_launcher" "$first_marker"; then
    old_project=$(sed -n '/^project=/{s///p;q;}' "$first_launcher")
    [[ $old_project != "$(sh_quote "$repo")" ]] || old_project=
fi
for file in "${old_files[@]}"; do
    if [[ -f $file ]] && { ours "$file" "$cloud_marker" || ours "$file" "$app_marker" || ours "$file" "$first_marker"; }; then
        rm -f -- "$file"
        removed+=("$file")
    fi
done

echo "Done."
echo "  Command:      $launcher"
echo "  Menu entry:   $entry (name: BloodModels)"
echo "  Data folder:  $data (your models and serve.py; not the repo)"
echo "  Repo:         $repo (still needed; run ./install.sh again after moving it)"
if [[ -n $backup ]]; then
    echo "  serve.py was updated, the previous one is in $backup"
fi
if [[ -n $old_project ]]; then
    echo "Warning: the earlier version worked in $old_project. Models from the models.json there"
    echo "         were not taken over; copy them to $data/models.json if you need them."
fi
for file in "${removed[@]}"; do
    echo "  Removed:      $file (earlier version)"
done
# In a Git worktree .git is a file.
if [[ -f $repo/.git ]]; then
    echo "Warning: $repo is a Git worktree. If it is removed, the app no longer starts."
fi
if [[ :$PATH: != *":$bin_dir:"* ]]; then
    echo "Note: $bin_dir is not in PATH. In fish, run once: fish_add_path ~/.local/bin"
    echo "      The menu entry works without it."
fi
