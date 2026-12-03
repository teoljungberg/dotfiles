local helper = require("helper")
local ipc = require("hs.ipc")

hs.window.animationDuration = 0

hs.hotkey.bind({ "shift", "ctrl" }, "h", helper.moveLeft)
hs.hotkey.bind({ "shift", "ctrl" }, "l", helper.moveRight)
hs.hotkey.bind({ "shift", "ctrl" }, "k", helper.moveUp)
hs.hotkey.bind({ "shift", "ctrl" }, "j", helper.moveDown)
hs.hotkey.bind({ "cmd", "ctrl" }, "h", helper.moveWindowLeftHalfScreen)
hs.hotkey.bind({ "cmd", "ctrl" }, "l", helper.moveWindowRightHalfScreen)
hs.hotkey.bind({ "cmd", "shift", "ctrl" }, "h", helper.resizeLeft)
hs.hotkey.bind({ "cmd", "shift", "ctrl" }, "l", helper.resizeRight)
hs.hotkey.bind({ "cmd", "shift", "ctrl" }, "k", helper.resizeUp)
hs.hotkey.bind({ "cmd", "shift", "ctrl" }, "j", helper.resizeDown)
hs.hotkey.bind({ "cmd", "shift", "ctrl" }, "r", helper.reloadConfig)
hs.hotkey.bind({ "cmd", "alt", "ctrl" }, "h", helper.moveWindowToWestDisplay)
hs.hotkey.bind({ "cmd", "alt", "ctrl" }, "l", helper.moveWindowToEastDisplay)
hs.hotkey.bind({ "cmd", "alt", "ctrl" }, "k", helper.moveWindowToNorthDisplay)
hs.hotkey.bind({ "cmd", "alt", "ctrl" }, "j", helper.moveWindowToSouthDisplay)
hs.hotkey.bind({ "cmd", "alt", "ctrl" }, "f", helper.fullScreenWindow)
hs.hotkey.bind(
  { "cmd", "alt", "ctrl" },
  "o",
  helper.moveWindowLeftTwoThirdsScreen
)
hs.hotkey.bind(
  { "cmd", "alt", "ctrl" },
  "p",
  helper.moveWindowRightTwoThirdsScreen
)
hs.hotkey.bind({ "cmd", "shift", "ctrl" }, "c", helper.centralizeWindow)

-- The bundle ID is fetched with the following AppleScript:
--
-- `osascript -e 'id of app "NAME OF APP"'`
--
local applicationShortcutToBundleMapping = {
  [0] = { "com.superlogical.rex", "com.mitchellh.ghostty" },
  [1] = "org.mozilla.firefox",
  [2] = "com.apple.mail",
  [3] = "com.tinyspeck.slackmacgap",
  [4] = { "com.spotify.client", "rocks.spotifast.Spotifast" },
  [5] = false,
  [6] = false,
  [7] = false,
  [8] = false,
  [9] = "com.google.Chrome",
  ["m"] = "org.vim.MacVim",
  ["n"] = "com.apple.Notes",
}

for key, bundleIDs in pairs(applicationShortcutToBundleMapping) do
  if bundleIDs then
    hs.hotkey.bind(
      { "shift", "ctrl" },
      tostring(key),
      helper.toggleApplication(bundleIDs)
    )
  end
end

ipc.cliColors({ error = "", initial = "", output = "", input = "" })

helper.setupMouseFollowsFocus()

local local_init = (os.getenv("HOME") or "~") .. "/.hammerspoon/init.local.lua"

if hs.fs.attributes(local_init) then
  local chunk, load_error = loadfile(local_init)
  if chunk then
    local ok, run_error = pcall(chunk)
    if not ok then
      print("init.local.lua: " .. run_error)
    end
  else
    print("init.local.lua: " .. load_error)
  end
end
