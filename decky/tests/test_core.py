import io
import json
import os
import sys
import zipfile

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "py_modules"))
import wyrmwork_core as core  # noqa: E402

TOC = "## Interface: 16001\n## Title: Wyrmwork\n## Version: {v}\n"


def make_wow(home, prefix="compatdata/123", flavors=("_retail_",)):
    root = home / ".local/share/Steam/steamapps" / prefix / "pfx/drive_c/Program Files (x86)/World of Warcraft"
    for f in flavors:
        (root / f).mkdir(parents=True)
    return root


def make_zip(version="0.2.0", extra=None):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as zf:
        zf.writestr("Wyrmwork/Wyrmwork.toc", TOC.format(v=version))
        zf.writestr("Wyrmwork/Core.lua", "-- core")
        for name, data in (extra or {}).items():
            zf.writestr(name, data)
    return buf.getvalue()


RELEASE_JSON = {
    "tag_name": "v0.2.0",
    "name": "Wyrmwork 0.2.0",
    "published_at": "2026-11-28T10:00:00Z",
    "body": "notes",
    "assets": [
        {"name": "other.zip", "browser_download_url": "https://x/other.zip"},
        {"name": core.ASSET_NAME, "browser_download_url": "https://x/addon.zip"},
        {"name": core.PLUGIN_ASSET_NAME, "browser_download_url": "https://x/plugin.zip"},
    ],
}


def fake_fetch(zip_bytes):
    def fetch(url, timeout=20):
        if url.endswith("/releases/latest"):
            return json.dumps(RELEASE_JSON).encode()
        if url == "https://x/addon.zip":
            return zip_bytes
        raise AssertionError(f"unexpected url {url}")
    return fetch


# ---- discovery -------------------------------------------------------------

def test_finds_proton_install(tmp_path):
    make_wow(tmp_path, flavors=("_retail_", "_forever_", "_classic_era_"))
    targets = core.list_targets(str(tmp_path), core.Settings())
    paths = sorted(t["path"] for t in targets)
    assert len(paths) == 2
    assert paths[0].endswith("_forever_/Interface/AddOns")
    assert paths[1].endswith("_retail_/Interface/AddOns")
    assert all(t["installed"] is None and t["enabled"] for t in targets)
    assert targets[0]["label"].endswith("Proton prefix 123")


def test_finds_install_in_documents(tmp_path):
    root = tmp_path / "Documents" / "Games" / "World of Warcraft"
    (root / "_retail_").mkdir(parents=True)
    targets = core.list_targets(str(tmp_path), core.Settings())
    assert [t["path"] for t in targets] == [str(root / "_retail_/Interface/AddOns")]
    assert targets[0]["label"].endswith("Documents")


def test_ignores_wow_folder_without_game(tmp_path):
    (tmp_path / "Documents" / "World of Warcraft" / "Screenshots").mkdir(parents=True)
    assert core.list_targets(str(tmp_path), core.Settings()) == []


def test_no_install_found(tmp_path):
    assert core.list_targets(str(tmp_path), core.Settings()) == []


def test_custom_path_variants(tmp_path):
    root = tmp_path / "elsewhere/World of Warcraft"
    (root / "_retail_/Interface/AddOns").mkdir(parents=True)
    expected = str(root / "_retail_/Interface/AddOns")
    assert core.resolve_addons_dir(str(root)) == [expected]
    assert core.resolve_addons_dir(str(root / "_retail_")) == [expected]
    assert core.resolve_addons_dir(expected) == [expected]
    assert core.resolve_addons_dir(str(tmp_path / "nope")) == []

    s = core.Settings(custom_paths=[str(root)])
    targets = core.list_targets(str(tmp_path), s)
    assert [t["customSource"] for t in targets] == [str(root)]


def test_duplicates_removed(tmp_path):
    root = make_wow(tmp_path)
    s = core.Settings(custom_paths=[str(root)])
    assert len(core.list_targets(str(tmp_path), s)) == 1


def test_disabled_target(tmp_path):
    make_wow(tmp_path)
    path = core.list_targets(str(tmp_path), core.Settings())[0]["path"]
    s = core.Settings(disabled_targets=[path])
    assert core.list_targets(str(tmp_path), s)[0]["enabled"] is False


# ---- versions --------------------------------------------------------------

@pytest.mark.parametrize("latest,installed,expected", [
    ("0.2.0", "0.1.0", True),
    ("v0.1.0", "0.1.0", False),
    ("0.1.0", "0.2.0", False),
    ("0.10.0", "0.9.0", True),
    ("0.1.0", None, True),
    ("0.1.0", "unknown", True),
    # Pre-releases (preview channel) sort before their stable version.
    ("0.6.0", "0.6.0-beta2", True),
    ("0.6.0-beta2", "0.6.0", False),
    ("0.6.0-beta2", "0.6.0-beta1", True),
    ("0.6.0-beta1", "0.5.1", True),
    ("v0.6.0-beta1", "0.6.0-beta1", False),
])
def test_is_newer(latest, installed, expected):
    assert core.is_newer(latest, installed) is expected


def test_parse_release_picks_addon_asset():
    r = core.parse_release(RELEASE_JSON)
    assert r["version"] == "0.2.0"
    assert r["url"] == "https://x/addon.zip"
    assert r["pluginUrl"] == "https://x/plugin.zip"


def test_parse_release_without_asset():
    assert core.parse_release({"tag_name": "v1", "assets": []}) is None


# ---- installing ------------------------------------------------------------

def test_install_and_update(tmp_path):
    make_wow(tmp_path)
    target = core.list_targets(str(tmp_path), core.Settings())[0]["path"]

    fetch = fake_fetch(make_zip("0.2.0"))
    release = core.fetch_latest_release("x/y", fetch=fetch)
    results = core.download_and_install(release, [target], str(tmp_path / "tmp"), fetch=fetch)
    assert results == [{"path": target, "ok": True, "error": None}]
    assert core.installed_version(target) == "0.2.0"

    # Old files are replaced, not merged.
    stale = os.path.join(target, "Wyrmwork", "Stale.lua")
    open(stale, "w").close()
    core.download_and_install(release, [target], str(tmp_path / "tmp"), fetch=fetch)
    assert not os.path.exists(stale)
    assert not os.path.exists(os.path.join(target, "Wyrmwork.wyrmwork-old"))
    assert not os.path.exists(os.path.join(target, "Wyrmwork.wyrmwork-new"))


def test_update_preserves_texture_bytes_and_saved_variables(tmp_path):
    root = make_wow(tmp_path, flavors=("_forever_",))
    game = root / "_forever_"
    target = str(game / "Interface/AddOns")
    saved = game / "WTF/Account/Test/SavedVariables/Wyrmwork.lua"
    saved.parent.mkdir(parents=True)
    saved.write_text("WyrmworkDB = { theme = 2 }")
    # Binary data with transparent and opaque pixels must survive ZIP extraction.
    texture = b"\x00\x00\x02" + b"\x00\xff\x80\x00" * 64
    fetch = fake_fetch(make_zip("0.3.0", {"Wyrmwork/Textures/old.tga": texture}))
    release = core.fetch_latest_release("x/y", fetch=fetch)
    release = dict(release, version="0.3.0")
    assert core.download_and_install(release, [target], str(tmp_path / "tmp"), fetch=fetch)[0]["ok"]
    art_paths = [
        "crossbar-fade-mask",
        "crossbar-ledge-steel", "crossbar-ledge-accent",
        "dragon-left-steel", "dragon-left-accent",
        "dragon-right-steel", "dragon-right-accent",
        "crossbar-housing-steel", "crossbar-housing-accent",
        "unit-trim-steel", "unit-trim-accent",
        "minimap-trim-steel", "minimap-trim-accent",
        "cooldown-trim-steel", "cooldown-trim-accent",
        "forged-border", "forged-cradle", "forged-dragon", "forged-group",
        "forged-map", "forged-nest", "forged-row", "forged-unit",
    ]
    contents = {
        f"Wyrmwork/Textures/{name}.tga": texture + bytes([i])
        for i, name in enumerate(art_paths)
    }
    fetch = fake_fetch(make_zip("0.4.0", contents))
    release = dict(release, version="0.4.0")
    assert core.download_and_install(release, [target], str(tmp_path / "tmp"), fetch=fetch)[0]["ok"]
    assert core.installed_version(target) == "0.4.0"
    for path, data in contents.items():
        with open(os.path.join(target, path), "rb") as installed:
            assert installed.read() == data
    assert not os.path.exists(os.path.join(target, "Wyrmwork/Textures/old.tga"))
    assert saved.read_text() == "WyrmworkDB = { theme = 2 }"


def test_rejects_unsafe_zip(tmp_path):
    zp = tmp_path / "bad.zip"
    zp.write_bytes(make_zip(extra={"../evil.txt": "x"}))
    with pytest.raises(core.InstallError):
        core.extract_addon(str(zp), str(tmp_path / "out"))


def test_rejects_zip_without_toc(tmp_path):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as zf:
        zf.writestr("Something/else.lua", "")
    zp = tmp_path / "bad.zip"
    zp.write_bytes(buf.getvalue())
    with pytest.raises(core.InstallError):
        core.extract_addon(str(zp), str(tmp_path / "out"))


# ---- settings --------------------------------------------------------------

def test_settings_channel(tmp_path):
    p = str(tmp_path / "s.json")
    assert core.Settings().channel == "stable"
    core.Settings(channel="preview").save(p)
    assert core.Settings.load(p).channel == "preview"
    with open(p, "w") as f:
        f.write('{"channel": "nightly"}')
    assert core.Settings.load(p).channel == "stable", "unknown channels fall back to stable"


def test_settings_roundtrip(tmp_path):
    p = str(tmp_path / "s" / "settings.json")
    s = core.Settings(auto_update=False, custom_paths=["/a"])
    s.save(p)
    loaded = core.Settings.load(p)
    assert loaded.auto_update is False and loaded.custom_paths == ["/a"]
    assert core.Settings.load(str(tmp_path / "missing.json")).auto_update is True


# ---- enable / disable ------------------------------------------------------

def test_disable_and_enable(tmp_path):
    make_wow(tmp_path)
    target = core.list_targets(str(tmp_path), core.Settings())[0]["path"]
    fetch = fake_fetch(make_zip("0.2.0"))
    release = core.fetch_latest_release("x/y", fetch=fetch)
    core.download_and_install(release, [target], str(tmp_path / "tmp"), fetch=fetch)
    assert core.addon_state(target) == "enabled"

    assert core.set_addon_enabled(target, False) == "disabled"
    assert not os.path.exists(os.path.join(target, "Wyrmwork"))
    assert core.installed_version(target) == "0.2.0"

    # Updating a turned-off copy keeps it off
    fetch3 = fake_fetch(make_zip("0.3.0"))
    rel3 = dict(release, version="0.3.0")
    core.download_and_install(rel3, [target], str(tmp_path / "tmp"), fetch=fetch3)
    assert core.addon_state(target) == "disabled"
    assert core.installed_version(target) == "0.3.0"

    assert core.set_addon_enabled(target, True) == "enabled"
    assert core.installed_version(target) == "0.3.0"


def test_enable_when_missing_does_nothing(tmp_path):
    make_wow(tmp_path)
    target = core.list_targets(str(tmp_path), core.Settings())[0]["path"]
    assert core.set_addon_enabled(target, True) == "missing"


def test_rejects_bad_addon_names(tmp_path):
    with pytest.raises(ValueError):
        core.set_addon_enabled(str(tmp_path), True, "../evil")


def test_zip_that_unpacks_too_large_is_refused(tmp_path, monkeypatch):
    import zipfile
    z = tmp_path / "big.zip"
    with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("Wyrmwork/Wyrmwork.toc", "## Title: Wyrmwork\n")
        zf.writestr("Wyrmwork/pad.bin", b"\0" * 2048)
    monkeypatch.setattr(core, "MAX_UNPACKED", 1024)
    try:
        core.extract_addon(str(z), str(tmp_path / "x"))
    except core.InstallError as e:
        assert "too large" in str(e)
    else:
        raise AssertionError("expected InstallError")


def test_overlapping_search_bases_are_walked_once(monkeypatch, tmp_path):
    outer = tmp_path / "media" / "deck"
    inner = outer / "sdcard"
    inner.mkdir(parents=True)
    monkeypatch.setattr(core.glob, "glob", lambda pattern: (
        [str(outer)] if pattern == "/run/media/*" else
        [str(inner)] if pattern == "/run/media/*/*" else []))
    bases = core._search_bases(str(tmp_path / "home"))
    assert bases == [str(outer)]


def test_list_targets_reuses_given_roots(tmp_path):
    wow = tmp_path / "Documents" / "World of Warcraft" / "_retail_" / "Interface" / "AddOns"
    wow.mkdir(parents=True)
    assert core.list_targets(str(tmp_path), core.Settings(), roots=[]) == []
    roots = core.find_wow_roots(str(tmp_path))
    assert len(core.list_targets(str(tmp_path), core.Settings(), roots=roots)) == 1


def test_layout_module_and_forged_art_survive_upgrade(tmp_path):
    make_wow(tmp_path)
    target = core.list_targets(str(tmp_path), core.Settings())[0]["path"]
    saved = tmp_path.joinpath(target).parent.parent / "WTF" / "Account" / "123" / "SavedVariables" / "Wyrmwork.lua"
    saved.parent.mkdir(parents=True)
    saved.write_text("WyrmworkDB = { theme = 1 }")
    initial = fake_fetch(make_zip("0.8.0"))
    release = core.fetch_latest_release("x/y", fetch=initial)
    core.download_and_install(release, [target], str(tmp_path / "tmp"), fetch=initial)
    texture = b"\x00\x02\xff\xa5" * 64
    updated = fake_fetch(make_zip("0.9.0", {
        "Wyrmwork/Layout.lua": b"-- native layout installer",
        "Wyrmwork/Textures/forged-crest.tga": texture,
        "Wyrmwork/Textures/forged-spark.tga": texture,
        "Wyrmwork/Textures/forged-embrace.tga": texture,
        "Wyrmwork/Textures/forged-light.tga": texture,
        "Wyrmwork/Textures/forged-iron-diamond.tga": texture,
        "Wyrmwork/Textures/forged-fitted-xp.tga": texture,
        "Wyrmwork/Textures/forged-suite-aura.tga": texture,
    }))
    core.download_and_install(dict(release, version="0.9.0"), [target], str(tmp_path / "tmp"), fetch=updated)
    with open(os.path.join(target, "Wyrmwork", "Layout.lua"), "rb") as f:
        assert f.read() == b"-- native layout installer"
    for filename in ("forged-crest.tga", "forged-spark.tga", "forged-embrace.tga", "forged-light.tga",
                      "forged-iron-diamond.tga", "forged-fitted-xp.tga", "forged-suite-aura.tga"):
        with open(os.path.join(target, "Wyrmwork", "Textures", filename), "rb") as f:
            assert f.read() == texture
    assert saved.read_text() == "WyrmworkDB = { theme = 1 }"
