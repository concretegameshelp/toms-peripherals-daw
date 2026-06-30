local w = {}

local box2d = require("Math/Box2d")
local colors = require("Misc/Colors")
local baseUI = require("BaseUI")

w.window = nil
w.gpu = nil
w.buttons = {}
w.textLabels = {}
w.imageLabels = {}
w.animatedLabels = {}
w.closestPlayerEvent = nil
w.open = nil
w.close = nil
w.frame = 1
local patternDisplay
local tracks
local sharedTable
local diskReader
local songPlayer
local songMaker
local playHeader
local horzScrollBar
local horzScrollValue = 0
local songName
local playPauseLabel 
local playPauseButton
local speakerLeft
local speakerRight

currentWindow = _G.globalCurrentWindow

local function redrawElement(element, element2, element3, element4)
    element.redraw()
    if element2 then
        element2.redraw()
    end
    if element3 then
        element3.redraw()
    end
    if element4 then
        element4.redraw()
    end
    w.window.sync()
    w.gpu.sync()
end

local function saveDiskData()
    if diskReader and diskReader.hasData() and diskReader.getMountPath() then
        local filePath = fs.combine(diskReader.getMountPath(), "data.lua")
        local file = fs.open(filePath, "w")
        if file then
            file.write("return " .. textutils.serialize(_G.globalCurrentSong))
            file.close()
        end
    end
end

function w.create(gpu, window, windows, sT, sL, sR, dR, sP)
    w.window = window
    w.gpu = gpu
    sharedTable = sT
    diskReader = dR
    songPlayer = sP
    speakerLeft = sL
    speakerRight = sR

    baseUI.setBackgroundToImage(gpu, "backgroun.png", window)

    local songEditButton = baseUI.createButton(
        box2d.create({x = 5, y = 114}, {x = 51, y = 11}), 0.5, colors.fgg, window, "Song",
        colors.tc, colors.lcc, nil,
        false,
        {
            onClick = function()
                speakerLeft.playNote("basedrum", 0.25, 20)
                speakerRight.playNote("basedrum", 0.25, 10)
            end
        }
    )

    local patternEditButton = baseUI.createButton(
        box2d.create({x = 138, y = 114}, {x = 51, y = 11}), 0.5, colors.fgg, window, "Pattern",
        colors.tc, colors.bg, nil,
        false,
        {
            onClick = function()
                speakerLeft.playNote("basedrum", 0.25, 20)
                speakerRight.playNote("basedrum", 0.25, 10)

                w.close()
                _G.globalCurrentWindow = windows.pianoRoll
                if _G.globalCurrentWindow.open then
                    _G.globalCurrentWindow.open()
                end
                _G.globalCurrentWindow.window.sync()
                gpu.sync()
            end
        }
    )

    patternDisplay = baseUI.createButton(
        box2d.create({x = 81, y = 114}, {x = 30, y = 10}), 0.4, colors.fgg, window, "1",
        colors.tc, colors.bg, nil,
        true,
        {
            onClick = function(mouseButton) -- onClick
                if mouseButton == 1 then
                    speakerLeft.playNote("hat", 0.25, 19)
                    speakerRight.playNote("hat", 0.25, 19)
                    
                    patternDisplay.t = "-"
                    redrawElement(patternDisplay)
                end
            end,
            onScroll = function(direction) -- onScroll
                if direction == -1 then
                    if sharedTable.patternSelected < 99 then
                        speakerLeft.playNote("hat", 0.25, 20)
                        speakerRight.playNote("hat", 0.25, 20)

                        sharedTable.patternSelected = sharedTable.patternSelected + 1

                        patternDisplay.t = tostring(sharedTable.patternSelected)
                        redrawElement(patternDisplay)
                    end
                elseif direction == 1 then
                    if sharedTable.patternSelected > 1 then
                        speakerLeft.playNote("hat", 0.25, 18)
                        speakerRight.playNote("hat", 0.25, 18)

                        sharedTable.patternSelected = sharedTable.patternSelected - 1

                        patternDisplay.t = tostring(sharedTable.patternSelected)
                        redrawElement(patternDisplay)
                    end
                end
            end,
            onUnfocus = function() -- unfocus
                local input = tonumber(patternDisplay.t)

                if input and input >= 1 and input <= 99 then
                    sharedTable.patternSelected = input
                    speakerLeft.playNote("pling", 0.3, 13)
                    speakerRight.playNote("pling", 0.4, 13)
                else
                    speakerLeft.playNote("banjo", 0.3, 15)
                    speakerRight.playNote("banjo", 0.3, 13)
                end

                patternDisplay.t = tostring(sharedTable.patternSelected)
                redrawElement(patternDisplay)
            end,
            onKeyTyped = function(keyId) -- keyTyped
                if keyId >= 48 and keyId <= 58 then
                    local number = (keyId == 48 and 0) or (keyId - 48)

                    if patternDisplay.t == "-" then
                        patternDisplay.t = tostring(number) 
                    elseif string.len(patternDisplay.t) < 2 then
                        patternDisplay.t = patternDisplay.t .. tostring(number)
                    end
                    redrawElement(patternDisplay)
                end
                
                if keyId == 259 then
                    if patternDisplay.t ~= "-" then
                        local text = patternDisplay.t

                        if string.len(text) == 1 then
                            patternDisplay.t = "-"
                        else
                            text = string.sub(text, 1, string.len(text)-1)
                            patternDisplay.t = text
                        end

                        redrawElement(patternDisplay)
                    end
                end
            end
        }
    )

    local patternPlus = baseUI.createButton(
        box2d.create({x = 115, y = 115}, {x = 8, y = 8}), 4, colors.gc, window, "+",
        colors.tc, colors.darkerGc, nil,
        false,
        {
            onClick = function()
                speakerLeft.playNote("hat", 0.25, 20)
                speakerRight.playNote("hat", 0.25, 20)
                
                if sharedTable.patternSelected < 99 then
                    sharedTable.patternSelected = sharedTable.patternSelected + 1

                    patternDisplay.t = tostring(sharedTable.patternSelected)
                    patternDisplay.redraw()
                    window.sync()
                    gpu.sync()
                end

            end
        }
    )

    local patternMinus = baseUI.createButton(
        box2d.create({x = 69, y = 115}, {x = 8, y = 8}), 4, colors.rc, window, "-",
        colors.tc, colors.darkerRc, nil,
        false,
        {
            onClick = function()
                speakerLeft.playNote("hat", 0.25, 18)
                speakerRight.playNote("hat", 0.25, 18)

                if sharedTable.patternSelected > 1 then
                    sharedTable.patternSelected = sharedTable.patternSelected - 1

                    patternDisplay.t = tostring(sharedTable.patternSelected)
                    patternDisplay.redraw()
                    window.sync()
                    gpu.sync()
                end
            end
        }
    )

    playPauseButton = baseUI.createButton(
        box2d.create({x = 4, y = 3}, {x = 12, y = 12}), 0, colors.darkenColor(colors.bg, 8), window, nil,
        nil, nil, nil,
        true,
        {
            onClick = function()
                speakerLeft.playNote("hat", 0.25, 18)
                speakerRight.playNote("hat", 0.25, 18)
                
                if songPlayer.playing then
                    songPlayer.playing = false
                else
                    songPlayer.firstCycle = true
                    songPlayer.playing = true
                end
            end
        }
    )

    playPauseLabel = baseUI.createImageLabel(
        box2d.create({x = 4, y = 3}, {x = 12, y = 12}), "Images/General/play.png", gpu, window, 1
    )

    local optionLabel = baseUI.createImageLabel(
        box2d.create({x = 177, y = 3}, {x = 12, y = 12}), "Images/General/gear.png", gpu, window, 1
    )

    local optionButton = baseUI.createButton(
        box2d.create({x = 177, y = 3}, {x = 12, y = 12}), 0, nil, window, nil,
        nil, nil, nil,
        true,
        {
            onClick = function()
                speakerLeft.playNote("hat", 0.25, 18)
                speakerRight.playNote("hat", 0.25, 18)
                
                w.close()
                _G.globalCurrentWindow = windows.songOptions
                if windows.songOptions.open then
                    windows.songOptions.open()
                end
                windows.songOptions.window.sync()
                gpu.sync()
            end
        }
    )

    songName = baseUI.createButton(
        box2d.create({x = 19, y = 4}, {x = 109, y = 10}), 0.4, colors.bg, window, _G.globalCurrentSong.songOptions.songName and _G.globalCurrentSong.songOptions.songName or "Song Name",
        colors.tc, colors.bg, nil,
        true,
        {
            onClick = function(mouseButton) -- onClick
                if mouseButton == 1 then
                    speakerLeft.playNote("hat", 0.25, 19)
                    speakerRight.playNote("hat", 0.25, 19)
                    
                    songName.t = "-"
                    redrawElement(songName)
                end
            end,
            onUnfocus = function() -- unfocus
                local input = tostring(songName.t)

                if input and input ~= "-" and string.len(input) < 20 then
                    _G.globalCurrentSong.songOptions.songName = input
                    speakerLeft.playNote("pling", 0.3, 13)
                    speakerRight.playNote("pling", 0.4, 13)
                    diskReader.setDiskLabel(input)
                else
                    speakerLeft.playNote("banjo", 0.3, 15)
                    speakerRight.playNote("banjo", 0.3, 13)
                end

                songName.t = _G.globalCurrentSong.songOptions.songName
                redrawElement(songName)
            end,
            onKeyTyped = function(keyId, isShiftHeld) -- keyTyped
                local character = nil

                if keyId == 32 then
                    character = " "
                elseif keyId >= 65 and keyId <= 90 then
                    if isShiftHeld then
                        character = string.char(keyId)
                    else
                        character = string.char(keyId):lower()
                    end
                elseif keyId >= 48 and keyId <= 57 then
                    if isShiftHeld then
                        local shiftNumbers = {
                            [48] = ")", [49] = "!", [50] = "@", [51] = "#", [52] = "$",
                            [53] = "%", [54] = "^", [55] = "&", [56] = "*", [57] = "("
                        }
                        character = shiftNumbers[keyId]
                    else
                        character = string.char(keyId)
                    end
                end

                if character then
                    if songName.t == "-" then
                        songName.t = character
                    elseif string.len(songName.t) < 20 then
                        songName.t = songName.t .. character
                    end
                    redrawElement(songName)
                end
                
                if keyId == 259 then
                    if songName.t ~= "-" then
                        local text = songName.t

                        if string.len(text) == 1 then
                            songName.t = "-"
                        else
                            text = string.sub(text, 1, string.len(text)-1)
                            songName.t = text
                        end

                        redrawElement(songName)
                    end
                end
            end
        }
    )

    horzScrollBar = baseUI.createButton(
        box2d.create({x = 14, y = 101}, {x = 175, y = 7}), 0, colors.dark28, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onScroll = function(direction)
                local patLen = _G.globalCurrentSong.songOptions.songLength or 12
                local maxScroll = math.max(0, patLen - 9)

                if direction == -1 and horzScrollValue < maxScroll then
                    horzScrollValue = horzScrollValue + 1
                    redrawElement(songMaker, horzScrollBar, playHeader)
                elseif direction == 1 and horzScrollValue > 0 then
                    horzScrollValue = horzScrollValue - 1
                    redrawElement(songMaker, horzScrollBar, playHeader)
                end
            end,
            onClick = function(sneak, x, y)
                if (type(sneak) == "number" and sneak == 1 or not sneak) then
                    local patLen = _G.globalCurrentSong.songOptions.songLength or 12
                    local maxScroll = math.max(0, patLen - 9)
                    
                    if maxScroll > 0 then
                        local thumbWidth = math.max(10, math.floor(173 * (9 / patLen)))
                        local dragAreaWidth = 173 - thumbWidth
                        
                        local trackX = x - 6 - (thumbWidth / 2)
                        local ratio = math.max(0, math.min(1, trackX / dragAreaWidth))
                        
                        local newState = math.floor((ratio * maxScroll) + 0.5)
                        
                        if horzScrollValue ~= newState then
                            horzScrollValue = newState
                            redrawElement(songMaker, horzScrollBar, playHeader)
                        end
                    end
                end
            end,
            onDrag = function(x, y)
                if sharedTable.dragging.left then
                    local patLen = _G.globalCurrentSong.songOptions.songLength or 12
                    local maxScroll = math.max(0, patLen - 9)
                    
                    if maxScroll > 0 then
                        local thumbWidth = math.max(10, math.floor(173 * (9 / patLen)))
                        local dragAreaWidth = 173 - thumbWidth
                        
                        local trackX = x - 6 - (thumbWidth / 2)
                        local ratio = math.max(0, math.min(1, trackX / dragAreaWidth))
                        
                        local newState = math.floor((ratio * maxScroll) + 0.5)
                        
                        if horzScrollValue ~= newState then
                            horzScrollValue = newState
                            redrawElement(songMaker, horzScrollBar, playHeader)
                        end
                    end
                end
            end,
            onRender = function(gpu)
                local patLen = _G.globalCurrentSong.songOptions.songLength or 12
                local maxScroll = math.max(0, patLen - 9)
                
                local ratio = math.min(1, 9 / patLen)
                
                local thumbWidth = math.max(10, math.floor(173 * ratio))
                
                local pixelsToAdd = 0
                if maxScroll > 0 then
                    local dragAreaWidth = 175 - thumbWidth
                    pixelsToAdd = math.floor((dragAreaWidth / maxScroll) * horzScrollValue)
                else
                    horzScrollValue = 0 
                end
                
                gpu.filledRectangle(15 + pixelsToAdd, 102, thumbWidth, 5, colors.lc)
                gpu.filledRectangle(16 + pixelsToAdd, 103, math.max(1, thumbWidth - 2), 3, colors.bg)
            end
        }
    )
    -- song maker
    songMaker = baseUI.createButton(
        box2d.create({x = 14, y = 27}, {x = 175, y = 73}), 0, colors.dark20, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onClick = function(sneak, x, y)
                local operation = type(sneak) == "number" and (sneak == 1 and true or false) or not sneak

                if not _G.globalCurrentSong.song then
                    _G.globalCurrentSong.song = {}
                end

                local relX = x - 14
                local relY = y - 28
                
                if relX >= 0 and relY >= 0 then
                    local barVisible = math.floor(relX / 19) + 1
                    local targetRow = math.floor(relY / 9) + 1
                    local targetBar = barVisible + horzScrollValue

                    if targetBar <= _G.globalCurrentSong.songOptions.songLength and targetRow <= 8 then
                        if not _G.globalCurrentSong.song[targetBar] then
                            _G.globalCurrentSong.song[targetBar] = {}
                        end

                        if operation then
                            _G.globalCurrentSong.song[targetBar][targetRow] = sharedTable.patternSelected
                        else
                            _G.globalCurrentSong.song[targetBar][targetRow] = false
                        end
                        redrawElement(songMaker, playHeader)
                    end
                end
            end,
            onDrag = function(x, y)
                local relX = x - 14
                local relY = y - 28
                
                if relX >= 0 and relY >= 0 then
                    local barVisible = math.floor(relX / 19) + 1
                    local targetRow = math.floor(relY / 9) + 1
                    local targetBar = barVisible + horzScrollValue

                    if targetBar <= _G.globalCurrentSong.songOptions.songLength and targetRow <= 8 then
                        if not _G.globalCurrentSong.song[targetBar] then
                            _G.globalCurrentSong.song[targetBar] = {}
                        end

                        if sharedTable.dragging.left then
                            if _G.globalCurrentSong.song[targetBar][targetRow] ~= sharedTable.patternSelected then
                                _G.globalCurrentSong.song[targetBar][targetRow] = sharedTable.patternSelected
                                redrawElement(songMaker, playHeader)
                            end
                        elseif sharedTable.dragging.right then
                            if _G.globalCurrentSong.song[targetBar][targetRow] then
                                _G.globalCurrentSong.song[targetBar][targetRow] = false
                                redrawElement(songMaker, playHeader)
                            end
                        end
                    end
                end
            end,
            onRender = function(gpu)
                for i = 1, 8 do
                    local color = (i%2 == 1) and colors.pianoWhite or colors.pianoBlack
                    gpu.filledRectangle(14, 28+((i-1)*9), 175, 8, color)
                end

                for i = 1, math.min(10, _G.globalCurrentSong.songOptions.songLength + 1) do
                    gpu.filledRectangle(13+((i-1)*19), 28, 1, 71, colors.barDividers)
                end
                
                for i = 1, 8 do
                    local color = (i%2 == 1) and colors.darkenColor(colors.pianoWhite, 10) or colors.darkenColor(colors.pianoBlack, 10)
                    local newX = 33+((math.min(8, _G.globalCurrentSong.songOptions.songLength-1))*19)+1

                    gpu.filledRectangle(newX, 28+((i-1)*9), 189-newX, 8, color)
                end
                
                for bar = 1, math.min(10, _G.globalCurrentSong.songOptions.songLength) do
                    local actualBar = bar + horzScrollValue
                    local songBar = _G.globalCurrentSong.song[actualBar]
                    
                    if songBar then
                        for y = 1, 8 do
                            local pattern = songBar[y]
                            if pattern then
                                local x = 15+(bar-1)*19
                                local newY = 28+((y-1)*9)
                                local patternText = string.format("%.0f", pattern)

                                gpu.filledRectangle(x, newY, 16, 8, colors.lcc)
                                gpu.filledRectangle(x+1, newY+1, 14, 6, colors.lc)

                                local fontSize = baseUI.fitFontSizeForText(window, patternText, 16, 8)

                                gpu.drawText(
                                    (x + (8)) - (gpu.getTextLength(patternText, fontSize, 1) / 2),
                                    newY + (4) - ((7 * (math.floor(fontSize))) / 2),
                                    patternText,
                                    colors.tc,
                                    colors.lc,
                                    fontSize,
                                    1
                                )
                            end
                        end
                    end
                end
            end
        }
    )

    tracks = baseUI.createButton(
        box2d.create({x = 5, y = 19}, {x = 8, y = 89}), 0, colors.dark28, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onRender = function(gpu)
                -- bottom and topper
                gpu.filledRectangle(5, 19, 8, 8, colors.fgg)
                gpu.filledRectangle(5, 100, 8, 8, colors.fgg)
                
                for i = 1, 8 do
                    local text = string.format("%.0f", i)

                    local fontSize = baseUI.fitFontSizeForText(window, text, 16, 8)

                    gpu.drawText(
                        (5 + (4)) - (gpu.getTextLength(text, fontSize, 1) / 2),
                        (28+(i-1)*9) + (4) - ((7 * (math.floor(fontSize))) / 2),
                        text,
                        colors.tc,
                        colors.lc,
                        fontSize,
                        1
                    )
                end
            end
        }
    )

    playHeader = baseUI.createButton(
        box2d.create({x = 14, y = 19}, {x = 175, y = 7}), 0, colors.dark28, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onClick = function(sneak, x, y)
                if (type(sneak) == "number" and sneak == 1 or not sneak) then
                    local patLen = _G.globalCurrentSong.songOptions.songLength or 12
                    local maxPos = math.min(10, patLen)
                    local nearestPos = 1
                    local minDistance = 999
                    
                    for i = 1, maxPos do
                        local posX = 13 + (i - 1) * 19
                        
                        local dist = math.abs(x - posX)
                        if dist < minDistance then
                            minDistance = dist
                            nearestPos = i
                        end
                    end
                    
                    if songPlayer.songPlayHeadPosition ~= nearestPos then
                        local patternTicks = 4 * (_G.globalCurrentSong.songOptions.patternLength or 4)

                        songPlayer.songPlayHeadPosition = nearestPos + horzScrollValue
                        songPlayer.songTickPosition = (songPlayer.songPlayHeadPosition - 1) * patternTicks + 1

                        redrawElement(songMaker, playHeader)
                    end
                end
            end,
            onDrag = function(x, y)
                if sharedTable.dragging.left then
                    local patLen = _G.globalCurrentSong.songOptions.songLength or 12
                    local maxPos = math.min(10, patLen)
                    local nearestPos = 1
                    local minDistance = 999
                    
                    for i = 1, maxPos do
                        local posX = 13 + (i - 1) * 19
                        
                        local dist = math.abs(x - posX)
                        if dist < minDistance then
                            minDistance = dist
                            nearestPos = i
                        end
                    end
                    
                    if songPlayer.songPlayHeadPosition ~= nearestPos then
                        local patternTicks = 4 * (_G.globalCurrentSong.songOptions.patternLength or 4)

                        songPlayer.songPlayHeadPosition = nearestPos + horzScrollValue
                        songPlayer.songTickPosition = (songPlayer.songPlayHeadPosition - 1) * patternTicks + 1
                        
                        redrawElement(songMaker, playHeader)
                    end
                end
            end,
            onRender = function(gpu)
                local totalSteps = math.min(10, (_G.globalCurrentSong.songOptions.songLength and _G.globalCurrentSong.songOptions.songLength+1 or 12))
                
                for i = 1, totalSteps do
                    gpu.filledRectangle(13 + (i - 1) * 19, 20, 1, 8, colors.barDividers)
                end

                local headX = 13 + (songPlayer.songPlayHeadPosition - 1) * 19
                
                headX = headX - (horzScrollValue * 19) 
                
                if headX >= 13 and headX <= 184 then
                    if songPlayer.playing then
                        gpu.filledRectangle(headX, 19, 1, 80, colors.gc)
                    else
                        gpu.filledRectangle(headX, 19, 1, 80, colors.bc)
                    end
                end
            end
        }
    )


    local saveButton = baseUI.createButton(
        box2d.create({x = 132, y = 4}, {x = 42, y = 10}), 4, colors.bc, window, "SAVE",
        colors.tc, colors.darkerBc, nil,
        false,
        {
            onClick = function()
                saveDiskData()
                speakerLeft.playNote("pling", 0.3, 13)
                speakerRight.playNote("pling", 0.3, 13)
            end
        }
    )

    -- seperators
    table.insert(w.textLabels, baseUI.createTextLabel(
        box2d.create({x = 4, y = 109}, {x = 186, y = 1}), 0, colors.lc, window, "",
        colors.tc, colors.black
    ))
    table.insert(w.textLabels, baseUI.createTextLabel(
        box2d.create({x = 4, y = 17}, {x = 186, y = 1}), 0, colors.lc, window, "",
        colors.tc, colors.black
    ))


    table.insert(w.buttons, songEditButton)
    table.insert(w.buttons, patternEditButton)
    table.insert(w.buttons, patternPlus)
    table.insert(w.buttons, patternMinus)
    table.insert(w.buttons, patternDisplay)
    table.insert(w.buttons, saveButton)
    table.insert(w.buttons, playPauseButton)
    table.insert(w.imageLabels, playPauseLabel)
    table.insert(w.buttons, songName)
    table.insert(w.imageLabels, optionLabel)
    table.insert(w.buttons, optionButton)
    table.insert(w.buttons, playHeader)
    table.insert(w.buttons, songMaker)
    table.insert(w.buttons, horzScrollBar)
    table.insert(w.buttons, tracks)


    print("what")
   
    w.frame = 1
end

local lastPlayheadPosition = 1

function w.loop()
    if songPlayer then
        if songPlayer.songPlayHeadPosition ~= lastPlayheadPosition then
            lastPlayheadPosition = songPlayer.songPlayHeadPosition
            songMaker.redraw()
            playHeader.redraw()
        end
        if songPlayer.playing then
            if playPauseLabel.fn == "Images/General/play.png" then
                playPauseLabel.fn = "Images/General/pause.png"
                songMaker.redraw()
                playHeader.redraw()
                playPauseButton.redraw()
                playPauseLabel.redraw()
            end
        else
            if playPauseLabel.fn == "Images/General/pause.png" then
                playPauseLabel.fn = "Images/General/play.png"
                songMaker.redraw()
                playHeader.redraw()
                playPauseButton.redraw()
                playPauseLabel.redraw()
            end
        end

        w.window.sync()
        w.gpu.sync()
    end
end

function w.char(char)
    if char == "e" then
        speakerLeft.playNote("hat", 0.25, 20)
        speakerRight.playNote("hat", 0.25, 20)
        
        if sharedTable.patternSelected < 99 then
            sharedTable.patternSelected = sharedTable.patternSelected + 1

            patternDisplay.t = tostring(sharedTable.patternSelected)
            patternDisplay.redraw()
        end
    elseif char == "q" then
        speakerLeft.playNote("hat", 0.25, 18)
        speakerRight.playNote("hat", 0.25, 18)
        
        if sharedTable.patternSelected > 1 then
            sharedTable.patternSelected = sharedTable.patternSelected - 1

            patternDisplay.t = tostring(sharedTable.patternSelected)
            patternDisplay.redraw()
        end
    elseif char == " " then
        speakerLeft.playNote("hat", 0.25, 19)
        speakerRight.playNote("hat", 0.25, 19)
        
        if songPlayer.playing then
            songPlayer.playing = false
        else
            songPlayer.firstCycle = true
            songPlayer.playing = true
        end
    end
end

function w.open()
    if not _G.globalCurrentSong.songOptions.songLength then
        _G.globalCurrentSong.songOptions.songLength = 12
    end

    songPlayer.playingOption = 2
    songPlayer.songPlayHeadPosition = 1
    songPlayer.songTickPosition = 1
    if songPlayer.playing then
        songPlayer.playing = false
    end

    if sharedTable then
        songMaker.redraw()
        playHeader.redraw()
        horzScrollBar.redraw()
        patternDisplay.t = tostring(sharedTable.patternSelected)
        patternDisplay.redraw()
        w.window.sync()
        w.gpu.sync()
    end
end

function w.disk()
    songName.t = diskReader.getDiskLabel() or "Song Name"
    redrawElement(songName)
end

function w.close()
    if sharedTable and sharedTable.elementInFocus and diskReader.isDiskPresent() then
        if sharedTable.elementInFocus.unfocus then
            sharedTable.elementInFocus.unfocus()
        end
    end
end

return w