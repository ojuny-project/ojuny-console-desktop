{ pkgs }:
pkgs.runCommand "check-ojuny-console-theme-config"
  {
    nativeBuildInputs = [ pkgs.python3 ];
  }
  ''
    export HOME=$TMPDIR/home
    mkdir -p "$HOME"

    config="$HOME/config.json"
    # INVENTORY: theme.13.3
    marker="$HOME/state/theme-enrolled"

    printf '{"themes": {"activeTheme": "default"}}\n' > "$config"

    # INVENTORY: theme.10.3
    python3 ${../lib/theme-config.py} "$config" ojuny-console "$marker"
    python3 - "$config" <<'EOF'
    import json
    import sys

    data = json.load(open(sys.argv[1]))
    assert data["themes"]["activeTheme"] == "ojuny-console", data
    EOF

    printf '{"themes": {"activeTheme": "custom"}}\n' > "$config"
    python3 ${../lib/theme-config.py} "$config" ojuny-console "$marker"
    python3 - "$config" <<'EOF'
    import json
    import sys

    data = json.load(open(sys.argv[1]))
    assert data["themes"]["activeTheme"] == "custom", data
    EOF

    printf '{"themes": {"activeTheme": "default"}}\n' > "$config"
    python3 ${../lib/theme-config.py} "$config" ojuny-console "$marker"
    python3 - "$config" <<'EOF'
    import json
    import sys

    data = json.load(open(sys.argv[1]))
    assert data["themes"]["activeTheme"] == "ojuny-console", data
    EOF

    printf '{"themes": {"activeTheme": "custom"}}\n' > "$config"
    marker="$HOME/state/theme-enrolled-2"
    # INVENTORY: theme.10.4
    python3 ${../lib/theme-config.py} "$config" ojuny-console "$marker"
    python3 - "$config" <<'EOF'
    import json
    import sys

    data = json.load(open(sys.argv[1]))
    assert data["themes"]["activeTheme"] == "custom", data
    EOF

    printf '{"themes": {"activeTheme": "ojuny-console"}}\n' > "$config"
    # INVENTORY: theme.11.1
    python3 ${../lib/theme-config.py} "$config" other-theme "$HOME/state/theme-enrolled"
    python3 - "$config" <<'EOF'
    import json
    import sys

    data = json.load(open(sys.argv[1]))
    assert data["themes"]["activeTheme"] == "other-theme", data
    EOF

    touch $out
  ''
