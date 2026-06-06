------------------------------------------------------------
-- Vida Submarina (Solar2D) - Android + iOS (Touch)
-- Mas lento + adaptado a pantalla
------------------------------------------------------------
display.setStatusBar(display.HiddenStatusBar)

local CX, CY = display.contentCenterX, display.contentCenterY
local W, H   = display.contentWidth, display.contentHeight
math.randomseed(os.time())

------------------------------------------------------------
-- Ajustes responsivos (escala segun pantalla)
------------------------------------------------------------
local minSide = math.min(W, H)
local fishSize   = math.max(44, math.floor(minSide * 0.09))  -- ~9% del lado menor
local algaSize   = math.max(36, math.floor(minSide * 0.075)) -- ~7.5%
local trashSize  = math.max(28, math.floor(minSide * 0.06))  -- ~6%
local hudSize    = math.max(18, math.floor(minSide * 0.04))  -- ~4%
local titleSize  = math.max(20, math.floor(minSide * 0.05))

-- velocidades mas lentas (base)
local fishSpeed  = math.max(4, math.floor(minSide * 0.012))  -- aprox 5-7
local ALGA_MIN_S = 1
local ALGA_MAX_S = 3
local TRASH_MIN_S = 2
local TRASH_MAX_S = 4

------------------------------------------------------------
-- AUDIO
------------------------------------------------------------
local biteSound  = audio.loadSound("Bite.mp3")
local errorSound = audio.loadSound("Error.mp3")

------------------------------------------------------------
-- ESTADO DE JUEGO
------------------------------------------------------------
local points, lives = 0, 10
local level = 1
local gameOver = false

------------------------------------------------------------
-- GRUPOS
------------------------------------------------------------
local gWorld = display.newGroup()
local gUI    = display.newGroup()
local gOver  = display.newGroup()
gOver.isVisible = false

------------------------------------------------------------
-- FONDO
------------------------------------------------------------
local fondo = display.newImageRect(gWorld, "Fondo.png", W, H)
fondo.x, fondo.y = CX, CY

------------------------------------------------------------
-- HUD
------------------------------------------------------------
local puntosTxt = display.newText({
  parent = gUI, text = "Puntos: 0",
  x = 18, y = 18,
  font = native.systemFontBold, fontSize = hudSize
})
puntosTxt.anchorX, puntosTxt.anchorY = 0, 0

local vidasTxt = display.newText({
  parent = gUI, text = "Vidas: 10",
  x = 18, y = 18 + hudSize + 6,
  font = native.systemFontBold, fontSize = hudSize
})
vidasTxt.anchorX, vidasTxt.anchorY = 0, 0

local nivelTxt = display.newText({
    parent = gUI,
    text = "Nivel: 1",
    x = 18,
    y = 18 + (hudSize*2) + 12,
    font = native.systemFontBold,
    fontSize = hudSize
})
nivelTxt.anchorX = 0
nivelTxt.anchorY = 0

local function updateHUD()
  puntosTxt.text = "Puntos: " .. points
  vidasTxt.text  = "Vidas: " .. lives
  nivelTxt.text  = "Nivel: " .. level
end
local function getDifficultyBonus()
    return math.floor(points / 10)
end

------------------------------------------------------------
-- PEZ
------------------------------------------------------------
local fish = display.newImageRect(gWorld, "Pez.png", fishSize, fishSize)
fish.x, fish.y = CX, H - fishSize*1.2

local function clamp(v, mn, mx)
  if v < mn then return mn end
  if v > mx then return mx end
  return v
end

------------------------------------------------------------
-- OBJETOS QUE CAEN
------------------------------------------------------------
local algas, enemigos = {}, {}
local basuraImgs = { "lata.png", "llanta.png", "papel.png", "basura.png" }

local function randX(margin)
  margin = margin or 20
  return math.random(margin, W - margin)
end

local function resetFalling(obj, minY, maxY)
  obj.x = randX(20)
  obj.y = math.random(minY or (hudSize*2 + 30), maxY or math.floor(H*0.45))
end

local function createAlga()
  local a = display.newImageRect(gWorld, "Alga.png", algaSize, algaSize)
  resetFalling(a, math.floor(H*0.12), math.floor(H*0.45))
  local bonus = getDifficultyBonus()
    a.speed = math.random(
    ALGA_MIN_S + bonus,
    ALGA_MAX_S + bonus
    )
  algas[#algas+1] = a
end

local function createEnemy()
  local img = basuraImgs[math.random(1, #basuraImgs)]
  local e = display.newImageRect(gWorld, img, trashSize, trashSize)
  resetFalling(e, math.floor(H*0.12), math.floor(H*0.60))
  local bonus = getDifficultyBonus()
  e.speed = math.random(
    TRASH_MIN_S + bonus,
    TRASH_MAX_S + bonus
  )
  enemigos[#enemigos+1] = e
end

-- Cantidad adaptada: mas pantalla -> un poquito mas
local numAlgas = (W > 700 or H > 700) and 4 or 3
local numTrash = (W > 700 or H > 700) and 4 or 3

for i=1,numAlgas do createAlga() end
for i=1,numTrash do createEnemy() end

------------------------------------------------------------
-- COLISION (AABB con contentBounds)
------------------------------------------------------------
local function hit(a, b)
  local A, B = a.contentBounds, b.contentBounds
  return not (A.xMax < B.xMin or A.xMin > B.xMax or A.yMax < B.yMin or A.yMin > B.yMax)
end

------------------------------------------------------------
-- CONTROLES TOUCH (Pad)
------------------------------------------------------------
local move = { left=false, right=false, up=false, down=false }

local function makeBtn(label, x, y, size)
  local g = display.newGroup()
  gUI:insert(g)

  local bg = display.newRoundedRect(g, x, y, size, size, math.floor(size*0.25))
  bg:setFillColor(0,0,0,0.25)
  bg.strokeWidth = 2
  bg:setStrokeColor(1,1,1,0.35)

  local t = display.newText({
    parent = g, text = label, x = x, y = y,
    font = native.systemFontBold, fontSize = math.floor(size*0.42)
  })
  t:setFillColor(1,1,1,0.9)

  return bg
end

local btnSize = math.max(48, math.floor(minSide * 0.11))
local padX = btnSize*1.2
local padY = H - btnSize*1.2

-- Para evitar que quede "pegado" al borde inferior
local bottomMargin = 20
padY = H - btnSize*1.2 - bottomMargin

local btnLeft  = makeBtn("◀", padX - btnSize, padY, btnSize)
local btnRight = makeBtn("▶", padX + btnSize, padY, btnSize)
local btnUp    = makeBtn("▲", padX, padY - btnSize, btnSize)
local btnDown  = makeBtn("▼", padX, padY, btnSize)

local function bindHold(btn, key)
  btn:addEventListener("touch", function(event)
    if gameOver then return true end

    if event.phase == "began" then
      display.getCurrentStage():setFocus(event.target)
      move[key] = true
      event.target:setFillColor(0,0,0,0.40)

    elseif event.phase == "ended" or event.phase == "cancelled" then
      display.getCurrentStage():setFocus(nil)
      move[key] = false
      event.target:setFillColor(0,0,0,0.25)
    end
    return true
  end)
end

bindHold(btnLeft,  "left")
bindHold(btnRight, "right")
bindHold(btnUp,    "up")
bindHold(btnDown,  "down")

------------------------------------------------------------
-- GAME OVER UI
------------------------------------------------------------
local overBox = display.newRoundedRect(gOver, CX, CY, W*0.88, H*0.28, 22)
overBox:setFillColor(0,0,0,0.55)

local overTxt = display.newText({
  parent = gOver,
  text = "¡Perdiste!\nToca REINICIAR",
  x = CX, y = CY - 20,
  width = W*0.82,
  font = native.systemFontBold,
  fontSize = titleSize,
  align = "center"
})
overTxt:setFillColor(1, 0.25, 0.25)

local btnRestart = display.newRoundedRect(gOver, CX, CY + 60, W*0.45, 56, 16)
btnRestart:setFillColor(0.2, 0.85, 0.2)

local btnRestartTxt = display.newText({
  parent = gOver,
  text = "REINICIAR",
  x = CX, y = CY + 60,
  font = native.systemFontBold,
  fontSize = math.max(18, math.floor(titleSize*0.75))
})
btnRestartTxt:setFillColor(0,0,0)

local function showLevelMessage()
    local msg = display.newText({
        parent = gUI,
        text = "¡NIVEL " .. level .. "!",
        x = CX,
        y = CY,
        font = native.systemFontBold,
        fontSize = titleSize * 1.5
    })

    msg:setFillColor(1, 1, 0)

    transition.to(msg, {
        time = 1500,
        alpha = 0,
        y = CY - 80,
        onComplete = function()
            display.remove(msg)
        end
    })
end

------------------------------------------------------------
-- RESET JUEGO
------------------------------------------------------------
local function resetGame()
  points, lives = 0, 10
    level = 1
  gameOver = false
  gOver.isVisible = false
  updateHUD()


  fish.x, fish.y = CX, H - fishSize*1.2

  for i=1,#algas do
    resetFalling(algas[i], math.floor(H*0.12), math.floor(H*0.45))
    algas[i].speed = math.random(ALGA_MIN_S, ALGA_MAX_S)
  end

  for i=1,#enemigos do
    resetFalling(enemigos[i], math.floor(H*0.12), math.floor(H*0.60))
    enemigos[i].speed = math.random(TRASH_MIN_S, TRASH_MAX_S)
  end
end

btnRestart:addEventListener("tap", function()
  resetGame()
  return true
end)

------------------------------------------------------------
-- LOOP PRINCIPAL
------------------------------------------------------------
local function enterFrame()
  if gameOver then return end

  -- Movimiento pez
  local dx, dy = 0, 0
  if move.left  then dx = dx - fishSpeed end
  if move.right then dx = dx + fishSpeed end
  if move.up    then dy = dy - fishSpeed end
  if move.down  then dy = dy + fishSpeed end

  fish.x = clamp(fish.x + dx, fishSize*0.5, W - fishSize*0.5)
  fish.y = clamp(fish.y + dy, fishSize*0.5 + hudSize*2, H - fishSize*0.5)

  -- Algas (mas lentas)
  for i=1,#algas do
    local a = algas[i]
    a.y = a.y + a.speed

    if a.y - algaSize*0.5 > H then
      resetFalling(a, math.floor(H*0.12), math.floor(H*0.45))
      local bonus = getDifficultyBonus()
    a.speed = math.random(
    ALGA_MIN_S + bonus,
    ALGA_MAX_S + bonus
)
    end

    if hit(fish, a) then
    points = points + 1

    local newLevel = math.floor(points / 10) + 1

    if newLevel > level then
        level = newLevel
        showLevelMessage()
    end

    audio.play(biteSound)
    resetFalling(a, math.floor(H*0.12), math.floor(H*0.45))

    local bonus = getDifficultyBonus()
    a.speed = math.random(
        ALGA_MIN_S + bonus,
        ALGA_MAX_S + bonus
    )

    updateHUD()
end
end

  -- Basura (mas lenta)
  for i=1,#enemigos do
    local e = enemigos[i]
    e.y = e.y + e.speed

    if e.y - trashSize*0.5 > H then
      resetFalling(e, math.floor(H*0.12), math.floor(H*0.60))
      local bonus = getDifficultyBonus()
    e.speed = math.random(
    TRASH_MIN_S + bonus,
    TRASH_MAX_S + bonus
    )
    end

    if hit(fish, e) then
      lives = lives - 1
      audio.play(errorSound)
      resetFalling(e, math.floor(H*0.12), math.floor(H*0.60))
      local bonus = getDifficultyBonus()
      e.speed = math.random(
        TRASH_MIN_S + bonus,
        TRASH_MAX_S + bonus
      )
      updateHUD()

      if lives <= 0 then
        gameOver = true
        gOver.isVisible = true
        break
      end
    end
  end
end

Runtime:addEventListener("enterFrame", enterFrame)

updateHUD()