import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// claude-critter for any Hyprland (or other layer-shell) desktop, without
// Omarchy: a transparent strip laid over the top of each screen, on top of
// your own bar, where the critter lives. Run with:
//   quickshell -p /path/to/ports/hyprland/shell.qml
// Settings: ~/.config/claude-critter/config.json (see config.example.json).
ShellRoot {
  id: shell

  property var cfg: ({})
  function opt(key, fallback) { return cfg && cfg[key] !== undefined ? cfg[key] : fallback }

  readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/claude-critter"

  FileView {
    path: Quickshell.env("CLAUDE_CRITTER_CONFIG") || (shell.configDir + "/config.json")
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try { shell.cfg = JSON.parse(text()) }
      catch (e) { console.warn("claude-critter: bad config.json:", e) }
    }
  }

  // Theme for the fake code's syntax colours: the config's, else pywal's.
  readonly property string themeFile: opt("themeFile", "") !== ""
    ? String(opt("themeFile", "")).replace(/^~/, Quickshell.env("HOME"))
    : Quickshell.env("HOME") + "/.cache/wal/colors.json"

  Variants {
    // "screens": ["DP-1"] limits it to some monitors; empty = all.
    model: {
      var names = shell.opt("screens", [])
      var all = Quickshell.screens
      if (!names || names.length === 0) return all
      return all.filter(function(s) { return names.indexOf(s.name) >= 0 })
    }

    PanelWindow {
      id: strip
      required property var modelData
      screen: modelData

      readonly property bool bottom: shell.opt("position", "top") === "bottom"
      anchors.top: !bottom
      anchors.bottom: bottom
      anchors.left: true
      anchors.right: true
      implicitHeight: shell.opt("barHeight", 30)
      margins.top: bottom ? 0 : shell.opt("offsetY", 0)
      margins.bottom: bottom ? shell.opt("offsetY", 0) : 0

      color: "transparent"
      exclusionMode: ExclusionMode.Ignore      // takes no room: it sits on your bar
      WlrLayershell.layer: shell.opt("layer", "top") === "overlay" ? WlrLayer.Overlay : WlrLayer.Top
      WlrLayershell.namespace: "claude-critter"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      // Clicks pass through to the bar underneath, except on the bed (and on
      // the critter itself if "clickCritter" is on).
      mask: Region {
        item: critter.bedItem
        Region { item: shell.opt("clickCritter", false) ? critter.critterItem : null }
      }

      Critter {
        id: critter
        anchors.fill: parent
        homeFromRight: shell.opt("homeFromRight", 220)
        leftMargin: shell.opt("leftMargin", 260)
        centerGap: shell.opt("centerGap", 0)
        reduceMotion: shell.opt("reduceMotion", false)
        themeFile: shell.themeFile
        fgColor: shell.opt("foreground", "#cdd6f4")
        urgentColor: shell.opt("urgent", "#f38ba8")
      }
    }
  }
}
