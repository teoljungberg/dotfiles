local M = {}
local mouseFollowsFocus = require("mouse_follows_focus")
local numberOfCells = 32

local visibleWindowFilter = nil

-- `windowVisible` fires for every window that unhides, not just the focused
-- one, and native-tabbed apps (Ghostty) fire it in bursts whose windows briefly
-- report frames on the wrong screen, pinballing the mouse between displays.
-- Follow only when the unhidden window is also focused and on the current
-- screen; cross-screen follow stays with `windowFocused`.
local function followOnVisible(window)
  if not window or window ~= hs.window.focusedWindow() then
    return
  end

  local currentScreen = hs.mouse.getCurrentScreen()
  local windowScreen = window:screen()
  if currentScreen and windowScreen and currentScreen ~= windowScreen then
    return
  end

  mouseFollowsFocus.updateMouse(window)
end

function M.setupMouseFollowsFocus()
  mouseFollowsFocus.setup()

  if visibleWindowFilter then
    visibleWindowFilter:unsubscribeAll()
    visibleWindowFilter = nil
  end
  visibleWindowFilter =
    hs.window.filter.new():setDefaultFilter({ visible = true })
  visibleWindowFilter:subscribe(
    { hs.window.filter.windowVisible },
    followOnVisible
  )
end

hs.grid.setGrid(numberOfCells .. "x" .. numberOfCells)
hs.grid.setMargins({ w = 0, h = 0 })

function M.centralizeWindow()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveToUnit({ x = 1 / 8, y = 1 / 8, w = 6 / 8, h = 6 / 8 })
end

function M.fullScreenWindow()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:maximize(0)
end

function M.moveLeft()
  hs.grid.pushWindowLeft(hs.window.focusedWindow())
end

function M.moveRight()
  hs.grid.pushWindowRight(hs.window.focusedWindow())
end

function M.moveUp()
  hs.grid.pushWindowUp(hs.window.focusedWindow())
end

function M.moveDown()
  hs.grid.pushWindowDown(hs.window.focusedWindow())
end

function M.moveWindowLeftHalfScreen()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveToUnit({ x = 0, y = 0, w = 1 / 2, h = 1 })
  mouseFollowsFocus.focusWindow()
end

function M.moveWindowRightHalfScreen()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveToUnit({ x = 1 / 2, y = 0, w = 1 / 2, h = 1 })
  mouseFollowsFocus.focusWindow()
end

function M.moveWindowLeftTwoThirdsScreen()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveToUnit({ x = 0, y = 0, w = 2 / 3, h = 1 })
  mouseFollowsFocus.focusWindow()
end

function M.moveWindowRightTwoThirdsScreen()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveToUnit({ x = 1 / 3, y = 0, w = 2 / 3, h = 1 })
  mouseFollowsFocus.focusWindow()
end

function M.resizeLeft()
  hs.grid.resizeWindowThinner(hs.window.focusedWindow())
end

function M.resizeRight()
  hs.grid.resizeWindowWider(hs.window.focusedWindow())
end

function M.resizeUp()
  hs.grid.resizeWindowShorter(hs.window.focusedWindow())
end

function M.resizeDown()
  hs.grid.resizeWindowTaller(hs.window.focusedWindow())
end

function M.reloadConfig()
  hs.reload()
end

function M.moveWindowToWestDisplay()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveOneScreenWest()
  window:focus()
  mouseFollowsFocus.focusWindow()
end

function M.moveWindowToEastDisplay()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveOneScreenEast()
  window:focus()
  mouseFollowsFocus.focusWindow()
end

function M.moveWindowToNorthDisplay()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveOneScreenNorth()
  window:focus()
  mouseFollowsFocus.focusWindow()
end

function M.moveWindowToSouthDisplay()
  local window = hs.window.focusedWindow()
  if not window then
    return
  end
  window:moveOneScreenSouth()
  window:focus()
  mouseFollowsFocus.focusWindow()
end

-- A shortcut maps to a bundle ID or to a list of them, primary first. A
-- running secondary wins; when none of them runs, the primary is launched.
local function resolveBundleID(bundleIDs)
  if type(bundleIDs) == "string" then
    return bundleIDs
  end

  local primary = bundleIDs[1]
  for _, bundleID in ipairs(bundleIDs) do
    if bundleID ~= primary and hs.application.get(bundleID) then
      return bundleID
    end
  end

  return primary
end

function M.toggleApplication(bundleIDs)
  return function()
    local bundleID = resolveBundleID(bundleIDs)
    local front = hs.application.frontmostApplication()
    if front and front:bundleID() == bundleID then
      local unsuppress = mouseFollowsFocus.suppress()
      front:hide()
      hs.timer.doAfter(0.15, unsuppress)
    else
      hs.application.launchOrFocusByBundleID(bundleID)
      mouseFollowsFocus.focusWindow()
    end
  end
end

-- A value is either a bundle ID or a list of them, primary first; see
-- `resolveBundleID` for how a running secondary takes precedence.
--
-- The bundle ID is fetched with the following AppleScript:
--
-- `osascript -e 'id of app "NAME OF APP"'`
--
M.applicationShortcutToBundleMapping = {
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
  ["c"] = "com.anthropic.claudefordesktop",
  ["m"] = "org.vim.MacVim",
  ["n"] = "com.apple.Notes",
}

return M
