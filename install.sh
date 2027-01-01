#!/usr/bin/env bash
# Baut die App «BloodModels», richtet den eigenen Datenordner ein (Standard ~/bloodmodels) und legt den Befehl
# `bloodmodels` und den Eintrag im Anwendungsmenü an. Nur im eigenen Benutzerordner: kein sudo, keine
# Systempakete, kein Modal.
set -euo pipefail

[[ -n ${HOME:-} && $HOME == /* ]] || { echo "HOME ist nicht gesetzt." >&2; exit 1; }

# Das Repo ist der Ordner dieses Skripts, egal von wo es aufgerufen wird.
repo=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")
binary=$repo/dashboard/bloodmodels
bin_dir=$HOME/.local/bin
data_home=${XDG_DATA_HOME:-}
[[ $data_home == /* ]] || data_home=$HOME/.local/share
launcher=$bin_dir/bloodmodels
entry=$data_home/applications/bloodmodels.desktop
icon_source=$repo/assets/bloodmodels.svg
icon=$data_home/icons/hicolor/scalable/apps/bloodmodels.svg
# Steht in den erzeugten Dateien: nur was diese Zeile hat, wird überschrieben.
marker="# Erzeugt von install.sh (BloodModels)"
# Die Dateien früherer Fassungen («BloodCloud», davor «Modal» und «Modell-Dashboard») werden entfernt: Datei und die
# Zeile, an der man sie als eigene erkennt.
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
    [[ -f $repo/$file ]] || die "In $repo fehlt $file. install.sh muss im Repo liegen."
done

# ---- Voraussetzungen ----

missing=0
need() {
    printf 'Fehlt: %s\n       %s\n' "$1" "$2" >&2
    missing=1
}

blood=$HOME/.blood/bin/blood
[[ -x $blood ]] || need "Blood (erwartet in ~/.blood/bin)" \
    "Installer: https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.sh (herunterladen, ansehen, dann «sh install.sh»)"

cc=${BLOOD_CC:-clang}
if ! command -v "$cc" >/dev/null 2>&1; then
    need "Clang 16 oder neuer" "sudo pacman -S clang"
    cc=
fi

# Ohne Clang lässt sich nur am üblichen Ort nachsehen.
wgpu=/usr/lib/libwgpu_native.so
[[ -z $cc ]] || wgpu=$("$cc" -print-file-name=libwgpu_native.so)
[[ -e $wgpu ]] || need "wgpu-native" "paru -S wgpu-native"

# Die App sucht modal im PATH und danach in ~/.local/bin.
command -v modal >/dev/null 2>&1 || [[ -x $bin_dir/modal ]] ||
    need "Modal-CLI" "uv tool install modal   (oder: pipx install modal), danach anmelden mit: modal setup"

# Die App selbst braucht curl nicht. Blood lädt aber beim Bauen damit AWS-LC herunter, das TLS der App.
command -v curl >/dev/null 2>&1 || need "curl (nur zum Bauen)" "sudo pacman -S curl"

command -v secret-tool >/dev/null 2>&1 ||
    echo "Hinweis (optional): secret-tool fehlt, der API-Schlüssel wird dann in einer Datei gespeichert. Nachholen: sudo pacman -S libsecret"

if ((missing)); then
    die "Nichts wurde installiert. Bitte das Fehlende nachholen und ./install.sh nochmals ausführen."
fi

# ---- Ziele prüfen (bevor irgendetwas geändert wird) ----

# Ob eine Datei von install.sh stammt und überschrieben werden darf.
ours() { grep -qxF -- "$2" "$1" 2>/dev/null; }

for file in "$launcher" "$entry"; do
    if [[ -e $file || -L $file ]] && ! ours "$file" "$marker"; then
        die "$file gibt es schon und stammt nicht von install.sh. Bitte zuerst wegräumen."
    fi
done
# In der SVG-Datei steht die Kennzeichnung in einem XML-Kommentar.
if [[ -f $icon_source && ( -e $icon || -L $icon ) ]] &&
    ! grep -qF -- "$marker" "$icon" 2>/dev/null && ! cmp -s -- "$icon_source" "$icon"; then
    die "$icon gibt es schon und stammt nicht von install.sh. Bitte zuerst wegräumen."
fi

# Datenordner: die Variable, sonst der bei der letzten Installation gewählte, sonst ein schon
# vorhandenes ~/modal der früheren Fassung, sonst ~/bloodmodels.
data=${DASHBOARD_PROJECT_DIR:-}
chosen() { sed -n '/^# Datenordner: /{s///p;q;}' "$1"; }
if [[ -z $data && -f $launcher ]] && ours "$launcher" "$marker"; then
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
    # Der Ordner der Fassung «BloodCloud» hat Vorrang.
    [[ ! -f $HOME/bloodcloud/models.json ]] || data=$HOME/bloodcloud
fi
[[ $data == /* ]] || die "DASHBOARD_PROJECT_DIR muss ein absoluter Pfad sein, nicht «$data»."
[[ $data != *$'\n'* ]] || die "Der Pfad des Datenordners darf keinen Zeilenumbruch enthalten."
while [[ $data == */ && $data != / ]]; do data=${data%/}; done
resolved=$(readlink -m -- "$data")
if [[ $resolved == "$repo" || $resolved == "$repo"/* ]]; then
    die "Der Datenordner $data ist das Repo ($repo) oder liegt darin. Bitte mit DASHBOARD_PROJECT_DIR=/anderer/Ordner ./install.sh einen anderen wählen."
fi
[[ ! -e $data || -d $data ]] || die "$data ist kein Ordner."
# Auch ein anderer Checkout oder Worktree des Repos ist kein Datenordner.
[[ ! -f $data/install.sh || ! -f $data/dashboard/package.blood ]] ||
    die "Der Datenordner $data ist ein Checkout des Repos. Bitte mit DASHBOARD_PROJECT_DIR=/anderer/Ordner ./install.sh einen anderen wählen."

# Das serve.py dieser App erkennt man wie das Dashboard an diesen drei Stellen.
is_app_serve() {
    [[ -f $1 ]] && grep -qF 'modal.App(' "$1" && grep -qF '"models.json"' "$1" && grep -qF '"MODEL_ID"' "$1"
}

serve=$data/serve.py
backup=
if [[ -e $serve || -L $serve ]] && ! cmp -s -- "$repo/serve.py" "$serve"; then
    is_app_serve "$serve" ||
        die "$serve gibt es schon und gehört nicht zu dieser App. Bitte wegräumen oder einen anderen Datenordner wählen."
    # Eine frühere Sicherung wird nie überschrieben: serve.py.bak, dann .bak2, .bak3 und so weiter.
    backup=$serve.bak
    number=2
    while [[ -e $backup || -L $backup ]] && ! cmp -s -- "$serve" "$backup"; do
        backup=$serve.bak$number
        number=$((number + 1))
    done
fi
[[ ! -d $serve ]] || die "$serve ist ein Ordner."

# ---- Bauen ----

echo "Baue die App (beim ersten Mal dauert das etwas) ..."
(
    cd -- "$repo/dashboard"
    # Auf einem Rechner, der das Projekt noch nie gebaut hat, fehlen sonst die Pakete.
    "$blood" pkg fetch
    "$blood" build -o bloodmodels
)
[[ -x $binary ]] || die "Der Build hat kein Programm erzeugt: $binary"

# ---- Installieren ----

# Ein Wort in einfachen Anführungszeichen für sh.
sh_quote() {
    local q="'\\''"
    printf "'%s'" "${1//\'/$q}"
}

# Ein Wort in der Exec-Zeile: erst die Regeln für Exec, dann die für Werte in .desktop-Dateien.
desktop_quote() {
    printf '%s' "$1" | sed -e 's/[\\"`$]/\\&/g' -e 's/\\/\\\\/g' -e 's/%/%%/g' -e 's/^/"/' -e 's/$/"/'
}

mkdir -p -- "$data" "$bin_dir" "$data_home/applications"

# Zuerst neben dem Ziel schreiben, dann umbenennen: so bleibt nie eine halbe Datei zurück.
tmp=
trap '[[ -z $tmp ]] || rm -f -- "$tmp"' EXIT
put() { # Ziel Rechte; Inhalt von stdin
    tmp=$(mktemp "$1.XXXXXX")
    cat >"$tmp"
    chmod "$2" "$tmp"
    mv -f -- "$tmp" "$1"
    tmp=
}

# serve.py gehört zur App und wird aktualisiert; die bisherige Fassung wird vorher gesichert.
if [[ -n $backup && ! -e $backup ]]; then
    put "$backup" 644 <"$serve"
fi
put "$serve" 644 <"$repo/serve.py"

# models.json gehört dir: nur beim ersten Mal aus dem Repo übernehmen, nie überschreiben.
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
# Datenordner: $data
project=$(sh_quote "$data")
program=$(sh_quote "$binary")
if [ ! -x "\$program" ]; then
    echo "Die App fehlt: \$program. Im Repo ./install.sh ausführen." >&2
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
Comment=Sprachmodell auf Modal steuern und damit chatten
Exec=$(desktop_quote "$launcher")
Icon=$icon_name
Terminal=false
Categories=Development;
EOF

# Erst jetzt, wo die neuen Dateien stehen, die der früheren Fassung entfernen.
removed=()
# Zeigte der frühere Befehl auf einen anderen Ordner, wurden dessen Modelle nicht übernommen.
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

echo "Fertig."
echo "  Befehl:       $launcher"
echo "  Menüeintrag:  $entry (Name: BloodModels)"
echo "  Datenordner:  $data (deine Modelle und serve.py; nicht mit dem Repo verwechseln)"
echo "  Repo:         $repo (bleibt nötig; nach dem Verschieben ./install.sh nochmals ausführen)"
if [[ -n $backup ]]; then
    echo "  serve.py wurde aktualisiert, die bisherige Fassung liegt in $backup"
fi
if [[ -n $old_project ]]; then
    echo "Achtung: die frühere Fassung arbeitete in $old_project. Modelle aus der dortigen models.json"
    echo "         wurden nicht übernommen; übertrage sie bei Bedarf nach $data/models.json."
fi
for file in "${removed[@]}"; do
    echo "  Entfernt:     $file (frühere Fassung)"
done
# In einem Git-Worktree ist .git eine Datei.
if [[ -f $repo/.git ]]; then
    echo "Achtung: $repo ist ein Git-Worktree. Wird er entfernt, startet die App nicht mehr."
fi
if [[ :$PATH: != *":$bin_dir:"* ]]; then
    echo "Hinweis: $bin_dir ist nicht im PATH. In fish einmal ausführen: fish_add_path ~/.local/bin"
    echo "         Der Menüeintrag funktioniert auch ohne."
fi
