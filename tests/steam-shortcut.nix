{ pkgs }:
pkgs.runCommand "check-ojuny-console-shortcut"
  {
    nativeBuildInputs = [ pkgs.python3 ];
  }
  ''
    export HOME=$TMPDIR/home
    # INVENTORY: shortcut.4.1
    mkdir -p "$HOME/.local/share/Steam/userdata/123/config"

    mkdir -p "$TMPDIR/bin"
    cat > "$TMPDIR/bin/pgrep" <<'EOF'
    #!/bin/sh
    exit 1
    EOF
    chmod +x "$TMPDIR/bin/pgrep"
    export PATH="$TMPDIR/bin:$PATH"

    touch "$TMPDIR/settings"

    # INVENTORY: shortcut.1.5
    python3 ${../packages/steam-shortcut/ojuny-steam-shortcut.py} \
      --name "Ojuny Settings" \
      --exe "$TMPDIR/settings" \
      --start-dir "$TMPDIR"

    python3 - \
      "$HOME/.local/share/Steam/userdata/123/config/shortcuts.vdf" \
      "$TMPDIR/first-keys" \
      ${../packages/steam-shortcut/ojuny-steam-shortcut.py} <<'EOF'
    import importlib.util
    import sys

    path, keys_path, source = sys.argv[1], sys.argv[2], sys.argv[3]
    spec = importlib.util.spec_from_file_location("shortcut", source)
    module = importlib.util.module_from_spec(spec)
    sys.modules["shortcut"] = module
    spec.loader.exec_module(module)

    entries = module.read_file(open(path, "rb").read())
    open(keys_path, "w").write("\n".join(sorted(entries)))
    EOF

    python3 - \
      "$HOME/.local/share/Steam/userdata/123/config/shortcuts.vdf" \
      ${../packages/steam-shortcut/ojuny-steam-shortcut.py} <<'EOF'
    import importlib.util
    import sys

    path, source = sys.argv[1], sys.argv[2]
    spec = importlib.util.spec_from_file_location("shortcut", source)
    module = importlib.util.module_from_spec(spec)
    sys.modules["shortcut"] = module
    spec.loader.exec_module(module)

    entries = module.read_file(open(path, "rb").read())
    entry = next(iter(entries.values()))[1]
    entry["LastPlayTime"] = (module.TYPE_INT32, 1234)
    open(path, "wb").write(module.write_file(entries))
    EOF

    python3 ${../packages/steam-shortcut/ojuny-steam-shortcut.py} \
      --name "Ojuny Settings" \
      --exe "$TMPDIR/settings" \
      --start-dir "$TMPDIR"

    python3 - \
      "$HOME/.local/share/Steam/userdata/123/config/shortcuts.vdf" \
      ${../packages/steam-shortcut/ojuny-steam-shortcut.py} \
      "$TMPDIR/settings" \
      "$TMPDIR/first-keys" <<'EOF'
    import importlib.util
    import sys
    import zlib

    path, source, exe, keys_path = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
    spec = importlib.util.spec_from_file_location("shortcut", source)
    module = importlib.util.module_from_spec(spec)
    sys.modules["shortcut"] = module
    spec.loader.exec_module(module)

    entries = module.read_file(open(path, "rb").read())
    assert len(entries) == 1, entries
    entry = next(iter(entries.values()))[1]
    assert entry["AppName"][1] == "Ojuny Settings"
    assert entry["Exe"][1].strip('"') == exe
    assert entry["AllowDesktopConfig"][1] == 1
    assert entry["AllowOverlay"][1] == 1
    # INVENTORY: shortcut.7.5
    assert entry["LastPlayTime"][1] == 1234

    # INVENTORY: shortcut.6.1
    # INVENTORY: shortcut.6.2
    expected = (zlib.crc32(f'"{exe}"Ojuny Settings'.encode()) & 0xFFFFFFFF) | 0x80000000
    assert entry["appid"][1] & 0xFFFFFFFF == expected

    # INVENTORY: shortcut.9.2
    first_keys = open(keys_path).read().splitlines()
    assert sorted(entries) == first_keys, (sorted(entries), first_keys)

    # INVENTORY: shortcut.5.1
    assert module.write_file(entries) == open(path, "rb").read()
    EOF

    touch "$TMPDIR/app-one" "$TMPDIR/app-two"
    python3 ${../packages/steam-shortcut/ojuny-steam-shortcut.py} \
      --name "Concurrent One" \
      --exe "$TMPDIR/app-one" \
      --start-dir "$TMPDIR" &
    first=$!
    python3 ${../packages/steam-shortcut/ojuny-steam-shortcut.py} \
      --name "Concurrent Two" \
      --exe "$TMPDIR/app-two" \
      --start-dir "$TMPDIR" &
    second=$!
    wait "$first"
    wait "$second"

    python3 - \
      "$HOME/.local/share/Steam/userdata/123/config/shortcuts.vdf" \
      "$TMPDIR/app-one" \
      "$TMPDIR/app-two" \
      ${../packages/steam-shortcut/ojuny-steam-shortcut.py} <<'EOF'
    import importlib.util
    import sys

    path, first_exe, second_exe, source = sys.argv[1:5]
    spec = importlib.util.spec_from_file_location("shortcut", source)
    module = importlib.util.module_from_spec(spec)
    sys.modules["shortcut"] = module
    spec.loader.exec_module(module)

    entries = module.read_file(open(path, "rb").read())
    names = {entry[1]["AppName"][1] for entry in entries.values()}
    assert names == {"Ojuny Settings", "Concurrent One", "Concurrent Two"}, names
    assert {entry[1]["Exe"][1].strip('"') for entry in entries.values()} >= {first_exe, second_exe}
    EOF

    touch $out
  ''
