--- === PetHome ===
---
--- Sends your ChatGPT desktop pet back to its basket after it has been left
--- alone for a while, and shows a basket at its home spot.
---
--- Privacy & security:
---  * No network access, no shell commands, no telemetry.
---  * Only reads the position of small windows of the apps listed in
---    `appNames` and moves them. It never reads window contents.
---  * The only data stored is the home position (via hs.settings, on your Mac).

local obj = {}
obj.__index = obj

-- Metadata
obj.name = "PetHome"
obj.version = "1.0.0"
obj.author = "PetHome contributors"
obj.license = "MIT - https://opensource.org/licenses/MIT"

obj.spoonPath = hs.spoons.scriptPath()

------------------------------------------------------------------------------
-- Settings you can change in ~/.hammerspoon/init.lua BEFORE calling :start()
------------------------------------------------------------------------------

--- PetHome.idleSeconds
--- Variable
--- Seconds without hovering or dragging before the pet walks home (5–3600).
obj.idleSeconds = 30

--- PetHome.walkSeconds
--- Variable
--- How long the walk home takes, in seconds (0.2–10).
obj.walkSeconds = 2.0

--- PetHome.appNames
--- Variable
--- Exact app names or bundle IDs that host the pet window.
obj.appNames = { "com.openai.codex", "com.openai.chat", "ChatGPT", "ChatGPTHelper", "Codex" }

--- PetHome.maxPetSize
--- Variable
--- Windows larger than this (in points) are never treated as the pet.
obj.maxPetSize = 400

--- PetHome.showBasket
--- Variable
--- Show the basket image at the home position.
obj.showBasket = true

--- PetHome.basketImage
--- Variable
--- Absolute path to a PNG/JPG to use as basket. nil = bundled basket.png.
obj.basketImage = nil

--- PetHome.basketWidth
--- Variable
--- Basket width in points (40–1000). Height keeps the image's aspect ratio.
obj.basketWidth = 180

--- PetHome.basketOffset
--- Variable
--- Fine-tune where the basket sits relative to the pet, in points.
obj.basketOffset = { x = 0, y = 0 }

------------------------------------------------------------------------------
-- Internals
------------------------------------------------------------------------------

local SETTINGS_KEY = "PetHome.home"
local log = hs.logger.new("PetHome", "info")

local function clampNumber(v, lo, hi, default)
  if type(v) ~= "number" or v ~= v then return default end
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function mouseIsDown()
  local b = hs.eventtap.checkMouseButtons()
  return (b and (b.left or b.right or b.middle)) and true or false
end

local function pointInFrame(p, f)
  return p.x >= f.x and p.x <= f.x + f.w and p.y >= f.y and p.y <= f.y + f.h
end

-- Keep a top-left point fully on a screen.
local function clampToScreen(pt, size)
  local screen = hs.screen.find(hs.geometry.point(pt.x, pt.y)) or hs.screen.mainScreen()
  local sf = screen:fullFrame()
  return {
    x = math.max(sf.x, math.min(pt.x, sf.x + sf.w - size.w)),
    y = math.max(sf.y, math.min(pt.y, sf.y + sf.h - size.h)),
  }
end

function obj:_validate()
  self.idleSeconds = clampNumber(self.idleSeconds, 5, 3600, 30)
  self.walkSeconds = clampNumber(self.walkSeconds, 0.2, 10, 2.0)
  self.maxPetSize = clampNumber(self.maxPetSize, 50, 2000, 400)
  self.basketWidth = clampNumber(self.basketWidth, 40, 1000, 180)
  if type(self.basketOffset) ~= "table" then self.basketOffset = { x = 0, y = 0 } end
  self.basketOffset.x = clampNumber(self.basketOffset.x, -1000, 1000, 0)
  self.basketOffset.y = clampNumber(self.basketOffset.y, -1000, 1000, 0)
  if type(self.appNames) ~= "table" then self.appNames = { "ChatGPT" } end
end

function obj:_findPet()
  for _, name in ipairs(self.appNames) do
    if type(name) == "string" then
      -- hs.application.get matches exact names / bundle IDs only (no fuzzy search)
      local app = hs.application.get(name)
      if app then
        for _, w in ipairs(app:allWindows()) do
          local f = w:frame()
          if f.w > 0 and f.h > 0 and f.w <= self.maxPetSize and f.h <= self.maxPetSize then
            return w
          end
        end
      end
    end
  end
  return nil
end

function obj:_home(petFrame)
  local saved = hs.settings.get(SETTINGS_KEY)
  local home
  if type(saved) == "table" and type(saved.x) == "number" and type(saved.y) == "number" then
    home = { x = saved.x, y = saved.y }
  else
    -- Default: bottom-right corner of the main screen
    local sf = hs.screen.mainScreen():frame()
    home = { x = sf.x + sf.w - petFrame.w - 40, y = sf.y + sf.h - petFrame.h - 40 }
  end
  return clampToScreen(home, petFrame)
end

function obj:_loadBasketImage()
  local path = self.basketImage or (self.spoonPath .. "/basket.png")
  local img = hs.image.imageFromPath(path)
  if not img then log.w("Could not load basket image: " .. tostring(path)) end
  return img
end

function obj:_updateBasket(home, petFrame)
  if not self.showBasket then return self:_hideBasket() end
  self._basketImg = self._basketImg or self:_loadBasketImage()
  if not self._basketImg then return end

  local size = self._basketImg:size()
  local bw = self.basketWidth
  local bh = bw * (size.h / size.w)
  local frame = {
    x = home.x + petFrame.w / 2 - bw / 2 + self.basketOffset.x,
    y = home.y + petFrame.h - bh * 0.6 + self.basketOffset.y,
    w = bw, h = bh,
  }

  local key = string.format("%d,%d,%d,%d",
    math.floor(frame.x), math.floor(frame.y), math.floor(frame.w), math.floor(frame.h))
  if self._basket and self._basketKey == key then return end
  self:_hideBasket()
  -- A canvas without mouse callbacks is click-through.
  self._basket = hs.canvas.new(frame)
  self._basket[1] = { type = "image", image = self._basketImg, imageScaling = "scaleProportionally" }
  self._basket:level(hs.canvas.windowLevels.desktopIcon)
  self._basket:behavior({ "canJoinAllSpaces", "stationary" })
  self._basket:show()
  self._basketKey = key
end

function obj:_hideBasket()
  if self._basket then self._basket:delete() end
  self._basket, self._basketKey = nil, nil
end

function obj:_stopWalk()
  if self._walkTimer then self._walkTimer:stop() end
  self._walkTimer, self._walking = nil, false
end

function obj:_walkTo(win, target)
  self:_stopWalk()
  local start = win:topLeft()
  local t0 = hs.timer.secondsSinceEpoch()
  local dur = self.walkSeconds
  self._walking = true
  self._walkTimer = hs.timer.doEvery(1 / 30, function()
    if mouseIsDown() then return self:_stopWalk() end -- user grabbed it
    local p = math.min(1, (hs.timer.secondsSinceEpoch() - t0) / dur)
    local e = p < 0.5 and 2 * p * p or 1 - ((-2 * p + 2) ^ 2) / 2 -- ease in/out
    local ok = pcall(function()
      win:setTopLeft({ x = start.x + (target.x - start.x) * e, y = start.y + (target.y - start.y) * e })
    end)
    if not ok or p >= 1 then self:_stopWalk() end
  end)
end

function obj:_tick()
  local win = self:_findPet()
  if not win then
    self:_hideBasket()
    return
  end

  local f = win:frame()
  local home = self:_home(f)
  self:_updateBasket(home, f)

  local now = hs.timer.secondsSinceEpoch()
  if self._walking then
    self._lastPos, self._lastTouch = { x = f.x, y = f.y }, now
    return
  end

  local moved = not self._lastPos
    or math.abs(f.x - self._lastPos.x) > 2 or math.abs(f.y - self._lastPos.y) > 2
  local hovered = pointInFrame(hs.mouse.absolutePosition(), f)
  if moved or hovered or mouseIsDown() then self._lastTouch = now end
  self._lastPos = { x = f.x, y = f.y }

  local atHome = math.abs(f.x - home.x) < 3 and math.abs(f.y - home.y) < 3
  if not atHome and (now - (self._lastTouch or now)) >= self.idleSeconds then
    self:_walkTo(win, home)
  end
end

------------------------------------------------------------------------------
-- Public API
------------------------------------------------------------------------------

--- PetHome:setHomeHere()
--- Method
--- Saves the pet's current position as its new home.
function obj:setHomeHere()
  local win = self:_findPet()
  if not win then return hs.alert.show("PetHome: no pet window found") end
  local tl = win:topLeft()
  hs.settings.set(SETTINGS_KEY, { x = tl.x, y = tl.y })
  hs.alert.show("PetHome: new home saved")
  self:_tick()
end

--- PetHome:resetHome()
--- Method
--- Forgets the saved home (falls back to the bottom-right corner).
function obj:resetHome()
  hs.settings.clear(SETTINGS_KEY)
  hs.alert.show("PetHome: home reset")
  self:_tick()
end

--- PetHome:goHome()
--- Method
--- Sends the pet home right now.
function obj:goHome()
  local win = self:_findPet()
  if win then self:_walkTo(win, self:_home(win:frame())) end
end

--- PetHome:start()
--- Method
--- Starts watching the pet.
function obj:start()
  self:_validate()
  -- Without Accessibility permission Hammerspoon cannot see or move windows.
  if not hs.accessibilityState(true) then
    log.w("Accessibility permission missing")
    hs.alert.show("PetHome: allow Hammerspoon under System Settings > Privacy & Security > Accessibility", 6)
  end
  self._basketImg = nil
  self._lastTouch = hs.timer.secondsSinceEpoch()
  if self._timer then self._timer:stop() end
  self._timer = hs.timer.doEvery(1, function()
    local ok, err = pcall(function() self:_tick() end)
    if not ok then log.e(err) end
  end)
  log.i("started")
  return self
end

--- PetHome:stop()
--- Method
--- Stops watching and hides the basket.
function obj:stop()
  if self._timer then self._timer:stop() end
  self._timer = nil
  self:_stopWalk()
  self:_hideBasket()
  log.i("stopped")
  return self
end

--- PetHome:toggle()
--- Method
--- Starts or stops PetHome.
function obj:toggle()
  if self._timer then
    self:stop(); hs.alert.show("PetHome: off")
  else
    self:start(); hs.alert.show("PetHome: on")
  end
end

--- PetHome:bindHotkeys(mapping)
--- Method
--- Binds hotkeys. Supported keys: setHome, resetHome, goHome, toggle.
function obj:bindHotkeys(mapping)
  hs.spoons.bindHotkeysToSpec({
    setHome = function() self:setHomeHere() end,
    resetHome = function() self:resetHome() end,
    goHome = function() self:goHome() end,
    toggle = function() self:toggle() end,
  }, mapping)
  return self
end

return obj
