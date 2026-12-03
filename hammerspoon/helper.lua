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

-- The screens sit on a plane, so each display move is a unit offset from the
-- current screen: -1 west, 1 east, -1 south, 1 north. The offsets are our own
-- convention, positive up, not the screen coordinates `hs` uses, where y grows
-- downward. Hammerspoon only exposes the four moves by name.
local directionNames = {
  x = { [-1] = "West", [1] = "East" },
  y = { [-1] = "South", [1] = "North" },
}

local function directionName(dx, dy)
  return directionNames.x[dx] or directionNames.y[dy]
end

local function displayMove(dx, dy)
  local method = "moveOneScreen" .. directionName(dx, dy)

  return function()
    local window = hs.window.focusedWindow()
    if not window then
      return
    end
    window[method]()
    window:focus()
    mouseFollowsFocus.focusWindow()
  end
end

M.moveWindowToWestDisplay = displayMove(-1, 0)
M.moveWindowToEastDisplay = displayMove(1, 0)
M.moveWindowToNorthDisplay = displayMove(0, 1)
M.moveWindowToSouthDisplay = displayMove(0, -1)

-- `hs.application.get` asks LaunchServices about a bundle ID that is not
-- running, which costs about 40 ms, and a shortcut resolves on every keypress.
-- One snapshot of the running apps costs about 1 ms and answers every
-- candidate, so the keypress never waits on LaunchServices.
local function runningBundleIDs()
  local running = {}
  for _, app in ipairs(hs.application.runningApplications()) do
    local bundleID = app:bundleID()
    if bundleID then
      running[bundleID] = true
    end
  end
  return running
end

-- A shortcut maps to a bundle ID or to a list of them, primary first. A
-- running secondary wins; when none of them runs, the primary is launched.
local function resolveBundleID(bundleIDs)
  if type(bundleIDs) == "string" then
    return bundleIDs
  end

  local primary = bundleIDs[1]
  local running = runningBundleIDs()
  for _, bundleID in ipairs(bundleIDs) do
    if bundleID ~= primary and running[bundleID] then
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
      -- suppress() schedules its own release, so a failed hide cannot
      -- strand the token and leave mouse following dead until a reload.
      mouseFollowsFocus.suppress()
      front:hide()
    else
      hs.application.launchOrFocusByBundleID(bundleID)
      mouseFollowsFocus.focusWindow()
    end
  end
end

return M
