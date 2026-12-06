-- main.lua
local redCircle = { x = 0, y = 0, radius = 25 }
local blueCircles = {}
local score = 0
local gameRunning = false
local gamePaused = false
local soundOn = true
local font, fontComic
local windowWidth, windowHeight
local startScreen = true
local mobileDevice = false
local spawnTimer = 0
local spawnInterval = 3
local restartButton = { x = 350, y = 350, w = 100, h = 40 }
local audioPlayer

local mouseX, mouseY

local mobilePlatforms = {
    "Android", "iPhone", "iPad", "iPod", "BlackBerry", "Windows Phone"
}
function isMobile()
    local platform = love.system.getOS()
    for _, p in ipairs(mobilePlatforms) do
        if platform:find(p) then return true end
    end
    return false
end

function love.load()
    love.window.setTitle("Clicker Dodge")
    windowWidth, windowHeight = love.graphics.getDimensions()

    font = love.graphics.newFont(24)
 --   fontComic = love.graphics.newFont("assets/comicbd.ttf", 24)

    mouseX = windowWidth / 2
    mouseY = windowHeight / 2

    redCircle.x = windowWidth / 2
    redCircle.y = windowHeight / 2

    audioPlayer = love.audio.newSource("assets/music.wav", "stream")
    audioPlayer:setLooping(true)

    mobileDevice = isMobile()
    if mobileDevice then
        startScreen = false
        gameRunning = false
    end

    love.mouse.setVisible(true)
end

function love.mousemoved(x, y, dx, dy, istouch)
    if not mobileDevice then
        mouseX, mouseY = x, y
    end
end

function love.update(dt)
    if mobileDevice then return end
    if startScreen or not gameRunning or gamePaused then return end

    local dx = mouseX - redCircle.x
    local dy = mouseY - redCircle.y
    local dist = math.sqrt(dx * dx + dy * dy)

    local collisionDistance = redCircle.radius
    if dist <= collisionDistance then
        gameRunning = false
        audioPlayer:stop()
        return
    end

    local angle = math.atan2(dy, dx)
    local speed = 300
    redCircle.x = redCircle.x + math.cos(angle) * speed * dt
    redCircle.y = redCircle.y + math.sin(angle) * speed * dt

    redCircle.x = math.min(math.max(redCircle.x, redCircle.radius), windowWidth - redCircle.radius)
    redCircle.y = math.min(math.max(redCircle.y, redCircle.radius), windowHeight - redCircle.radius)

    spawnTimer = spawnTimer + dt
    if spawnTimer >= spawnInterval then
        spawnTimer = spawnTimer - spawnInterval
        spawnBlueCircle()
    end

    for i = #blueCircles, 1, -1 do
        local bc = blueCircles[i]
        bc.life = bc.life - dt
        if bc.life <= 0 then
            table.remove(blueCircles, i)
        end
    end
end

function love.draw()
	love.graphics.clear(1, 1, 1)
    love.graphics.setFont(fontComic or font)

    if mobileDevice then
        love.graphics.setColor(1, 0, 0)
        love.graphics.printf("Whoops! This game is intended for computers.\nPlease play on desktop.", 0, windowHeight/2 - 40, windowWidth, "center")
        return
    end

    if startScreen then
        love.graphics.setColor(0.1, 0.1, 0.1)
        love.graphics.rectangle("fill", 0, 0, windowWidth, windowHeight)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("Clicker Dodge", 0, windowHeight / 2 - 50, windowWidth, "center")
        love.graphics.rectangle("line", windowWidth/2 - 75, windowHeight/2, 150, 50)
        love.graphics.printf("Play", windowWidth/2 - 75, windowHeight/2 + 10, 150, "center")
        return
    end

    -- red circle
    love.graphics.setColor(1, 0, 0)
    love.graphics.circle("fill", redCircle.x, redCircle.y, redCircle.radius)

    -- blue circle
    love.graphics.setColor(0, 0, 1)
    for _, bc in ipairs(blueCircles) do
        love.graphics.circle("fill", bc.x, bc.y, bc.radius)
    end

    -- score
    love.graphics.setColor(0, 0, 0)
    love.graphics.print("Score: " .. score, windowWidth - 150, 20)

    if gamePaused then
        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.rectangle("fill", 0, 0, windowWidth, windowHeight)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("Paused...", 0, windowHeight / 2 - 20, windowWidth, "center")
    end

    if not gameRunning and not startScreen then
        love.graphics.setColor(1, 0, 0)
        love.graphics.printf("You lost!", 0, windowHeight / 2 - 80, windowWidth, "center")

        love.graphics.setColor(0.3, 0.7, 0.3)
        love.graphics.rectangle("fill", restartButton.x, restartButton.y, restartButton.w, restartButton.h)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("Restart", restartButton.x, restartButton.y + 10, restartButton.w, "center")
    end

    love.graphics.setColor(0, 0, 0)
    local soundIcon = soundOn and "🔈" or "🔇"
    love.graphics.print(soundIcon, 10, windowHeight - 40)
end

function spawnBlueCircle()
    local bc = {
        x = math.random(30, windowWidth - 30),
        y = math.random(30, windowHeight - 30),
        radius = 15,
        life = 3
    }
    table.insert(blueCircles, bc)
end

function love.mousepressed(x, y, button)
    if mobileDevice then return end
    if startScreen then
        if x >= windowWidth/2 - 75 and x <= windowWidth/2 + 75 and y >= windowHeight/2 and y <= windowHeight/2 + 50 then
            startScreen = false
            restartGame()
        end
        return
    end

    if not gameRunning then
        if x >= restartButton.x and x <= restartButton.x + restartButton.w and
           y >= restartButton.y and y <= restartButton.y + restartButton.h then
            restartGame()
            return
        end
    end

    if gameRunning and not gamePaused then
        for i = #blueCircles, 1, -1 do
            local bc = blueCircles[i]
            local dx = x - bc.x
            local dy = y - bc.y
            if math.sqrt(dx * dx + dy * dy) <= bc.radius then
                score = score + 1
                table.remove(blueCircles, i)
                break
            end
        end
    end

    if x <= 40 and y >= windowHeight - 50 then
        toggleSound()
    end
end

function love.keypressed(key)
    if mobileDevice then return end
    if key == "space" and gameRunning then
        togglePause()
    elseif key == "r" then
        restartGame()
    end
end

function togglePause()
    if not gameRunning then return end
    gamePaused = not gamePaused
    if gamePaused then
        audioPlayer:pause()
    else
        audioPlayer:play()
    end
end

function restartGame()
    gameRunning = true
    gamePaused = false
    score = 0
    blueCircles = {}
    spawnTimer = 0

    redCircle.x = math.random(redCircle.radius, windowWidth - redCircle.radius)
    redCircle.y = math.random(redCircle.radius, windowHeight - redCircle.radius)

    if soundOn then
        audioPlayer:play()
    else
        audioPlayer:pause()
    end
end

function toggleSound()
    soundOn = not soundOn
    if soundOn and gameRunning and not gamePaused then
        audioPlayer:play()
    else
        audioPlayer:pause()
    end
end
