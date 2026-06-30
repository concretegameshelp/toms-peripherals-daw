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
local instrument
local instrumentPopup
local volumeLeft
local volumeRight
local pianoRoll
local playHeader
local vertScrollBar
local horzScrollBar
local patternDisplay
local sharedTable
local diskReader
local horzScrollValue = 0
local vertScrollValue = 0
local instrumentScroll = 0
local playHeadPosition = 1
local popupActive = false
local songPlayer
local playPauseLabel
local playPauseButton
local speakerLeft
local speakerRight

local lastNotePlaced = 12

currentWindow = _G.globalCurrentWindow

local pianoLayout25 = {
    [1]  = 0, -- F# (Top)
    [2]  = 1, -- F
    [3]  = 1, -- E
    [4]  = 0, -- D#
    [5]  = 1, -- D
    [6]  = 0, -- C#
    [7]  = 1, -- C
    [8]  = 1, -- B
    [9]  = 0, -- A#
    [10] = 1, -- A
    [11] = 0, -- G#
    [12] = 1, -- G
    [13] = 0, -- F# (Middle)
    [14] = 1, -- F
    [15] = 1, -- E
    [16] = 0, -- D#
    [17] = 1, -- D
    [18] = 0, -- C#
    [19] = 1, -- C
    [20] = 1, -- B
    [21] = 0, -- A#
    [22] = 1, -- A
    [23] = 0, -- G#
    [24] = 1, -- G
    [25] = 0  -- F# (Bottom)
}

local instruments = {
    [1] = {
        displayName = "Harp",
        id = "harp"
    },
    [2] = {
        displayName = "Base Drum",
        id = "basedrum"
    },
    [3] = {
        displayName = "Snare",
        id = "snare"
    },
    [4] = {
        displayName = "Hat",
        id = "hat"
    },
    [5] = {
        displayName = "Bass",
        id = "bass"
    },
    [6] = {
        displayName = "Bell",
        id = "bell"
    },
    [7] = {
        displayName = "Flute",
        id = "flute"
    },
    [8] = {
        displayName = "Chime",
        id = "chime"
    },
    [9] = {
        displayName = "Guitar",
        id = "guitar"
    },
    [10] = {
        displayName = "Xylo",
        id = "xylophone"
    },
    [11] = {
        displayName = "Iron xylo",
        id = "iron_xylophone"
    },
    [12] = {
        displayName = "Cow Bell",
        id = "cow_bell"
    },
    [13] = {
        displayName = "Didgeri",
        id = "didgeridoo"
    },
    [14] = {
        displayName = "Bit",
        id = "bit"
    },
    [15] = {
        displayName = "Banjo",
        id = "banjo"
    },
    [16] = {
        displayName = "Pling",
        id = "pling"
    }
}

local volumeLeftValue = _G.globalCurrentSong.patternsOptions[1] and _G.globalCurrentSong.patternsOptions[1].volumeLeft or 1
local volumeRightValue = _G.globalCurrentSong.patternsOptions[1] and _G.globalCurrentSong.patternsOptions[1].volumeRight or 1

local function idToName(id)
    for _, instrument in ipairs(instruments) do
        if instrument.id == id then
            return instrument.displayName
        end
    end
    return nil
end

local function newPattern()
    if not _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected] then
        _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected] = {
            volumeLeft = 1,
            volumeRight = 1,
            instrument = "harp"
        }
    end

    volumeLeftValue = _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft
    volumeRightValue = _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight

    volumeLeft.t =  string.format("%.1f", _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft):gsub("%.0$", "")
    volumeRight.t = string.format("%.1f", _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight):gsub("%.0$", "")

    if songPlayer.playing then
        songPlayer.patternPlayHeadPosition = 1
        songPlayer.playing = false
    end

    songPlayer.patternData = _G.globalCurrentSong.patterns[sharedTable.patternSelected]

    if sharedTable then
        patternDisplay.t = tostring(sharedTable.patternSelected)
        instrument.t = idToName(_G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].instrument)
        instrument.redraw()
        patternDisplay.redraw()
        pianoRoll.redraw()
        vertScrollBar.redraw()
        horzScrollBar.redraw()
        volumeLeft.redraw()
        volumeRight.redraw()
        playHeader.redraw()
        w.window.sync()
        w.gpu.sync()
    end
end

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
        colors.tc, colors.bg, nil,
        false,
        {
            onClick = function()
                speakerLeft.playNote("basedrum", 0.25, 20)
                speakerRight.playNote("basedrum", 0.25, 10)

                w.close()
                _G.globalCurrentWindow = windows.songEdit
                if _G.globalCurrentWindow.open then
                    _G.globalCurrentWindow.open()
                end
                _G.globalCurrentWindow.window.sync()
                gpu.sync()
            end
        }
    )

    local patternEditButton = baseUI.createButton(
        box2d.create({x = 138, y = 114}, {x = 51, y = 11}), 0.5, colors.fgg, window, "Pattern",
        colors.tc, colors.darkerBc, nil,
        false,
        {
            onClick = function()
                speakerLeft.playNote("basedrum", 0.25, 20)
                speakerRight.playNote("basedrum", 0.25, 10)
            end,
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
                        newPattern()
                    end
                elseif direction == 1 then
                    if sharedTable.patternSelected > 1 then
                        speakerLeft.playNote("hat", 0.25, 18)
                        speakerRight.playNote("hat", 0.25, 18)

                        sharedTable.patternSelected = sharedTable.patternSelected - 1

                        patternDisplay.t = tostring(sharedTable.patternSelected)
                        redrawElement(patternDisplay)
                        newPattern()
                    end
                end
            end,
            onUnfocus = function() -- unfocus
                local input = tonumber(patternDisplay.t)

                if input and input >= 1 and input <= 99 then
                    sharedTable.patternSelected = input
                    speakerLeft.playNote("pling", 0.3, 13)
                    speakerRight.playNote("pling", 0.4, 13)
                    newPattern()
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
                    newPattern()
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
                    newPattern()
                end
            end
        }
    )
    
    volumeLeft = baseUI.createButton(
        box2d.create({x = 111, y = 5}, {x = 20, y = 8}), 0, colors.fgg, window, tostring(volumeLeftValue),
        colors.tc, colors.bg, nil,
        true,
        {
         onScroll = function(direction)
                if direction == -1 and volumeLeftValue < 1 then
                    volumeLeftValue = math.floor((volumeLeftValue + 0.1) * 10 + 0.5) / 10
                    _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft = volumeLeftValue

                    volumeLeft.t = tostring(tonumber(string.format("%.1f", volumeLeftValue)))
                    redrawElement(volumeLeft)

                    speakerLeft.playNote("hat", 0.25, 20)
                    speakerRight.playNote("hat", 0.25, 20)
                elseif direction == 1 and volumeLeftValue > 0 then
                    volumeLeftValue = math.floor((volumeLeftValue - 0.1) * 10 + 0.5) / 10
                    _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft = volumeLeftValue

                    volumeLeft.t = tostring(tonumber(string.format("%.1f", volumeLeftValue)))
                    redrawElement(volumeLeft)

                    speakerLeft.playNote("hat", 0.25, 18)
                    speakerRight.playNote("hat", 0.25, 18)
                end
            end
        }
    )

    volumeRight = baseUI.createButton(
        box2d.create({x = 153, y = 5}, {x = 20, y = 8}), 0, colors.fgg, window, tostring(volumeRightValue),
        colors.tc, colors.bg, nil,
        true,
        {
           onScroll = function(direction)
                if direction == -1 and volumeRightValue < 1 then
                    volumeRightValue = math.floor((volumeRightValue + 0.1) * 10 + 0.5) / 10
                    _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight = volumeRightValue

                    volumeRight.t = tostring(tonumber(string.format("%.1f", volumeRightValue)))
                    redrawElement(volumeRight)

                    speakerLeft.playNote("hat", 0.25, 20)
                    speakerRight.playNote("hat", 0.25, 20)
                elseif direction == 1 and volumeRightValue > 0 then
                    volumeRightValue = math.floor((volumeRightValue - 0.1) * 10 + 0.5) / 10
                    _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight = volumeRightValue

                    volumeRight.t = tostring(tonumber(string.format("%.1f", volumeRightValue)))
                    redrawElement(volumeRight)

                    speakerLeft.playNote("hat", 0.25, 18)
                    speakerRight.playNote("hat", 0.25, 18)
                end
            end
        }
    )
    local volumeLabel = baseUI.createTextLabel(
        box2d.create({x = 131, y = 4}, {x = 22, y = 10}), 0, colors.fgg, window, "VOL",
        colors.tc, colors.lc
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

    vertScrollBar = baseUI.createButton(
        box2d.create({x = 182, y = 27}, {x = 7, y = 73}), 0, colors.dark28, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onScroll = function(direction)
                if direction == 1 and vertScrollValue < 16 then
                    vertScrollValue = vertScrollValue + 1
                    redrawElement(pianoRoll, vertScrollBar)
                elseif direction == -1 and vertScrollValue > 0 then
                    vertScrollValue = vertScrollValue - 1
                    redrawElement(pianoRoll, vertScrollBar, playHeader)
                end
            end,
            onClick = function(sneak, x, y)
                local trackY = y - 38 
                local ratio = math.max(0, math.min(1, trackY / 51))
                
                local newState = math.floor((ratio * 16) + 0.5)
                
                if vertScrollValue ~= newState then
                    vertScrollValue = newState
                    redrawElement(pianoRoll, vertScrollBar, playHeader)
                end
            end,
            onDrag = function(x, y)
                if sharedTable.dragging.left then
                    local trackY = y - 38
                    local ratio = math.max(0, math.min(1, trackY / 51))
                    
                    local newState = math.floor((ratio * 16) + 0.5)
                    
                    if vertScrollValue ~= newState then
                        vertScrollValue = newState
                        redrawElement(pianoRoll, vertScrollBar, playHeader)
                    end
                end
            end,
            onRender = function(gpu)
                local pixelsToAdd = math.floor((51/16)*vertScrollValue)

                gpu.filledRectangle(183, 28+pixelsToAdd, 5, 20, colors.lc)
                gpu.filledRectangle(184, 29+pixelsToAdd, 3, 18, colors.bg)
            end
        }
    )

    horzScrollBar = baseUI.createButton(
        box2d.create({x = 5, y = 101}, {x = 184, y = 7}), 0, colors.dark28, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onScroll = function(direction)
                local patLen = _G.globalCurrentSong.songOptions.patternLength or 4
                local maxScroll = math.max(0, patLen - 5)

                if direction == -1 and horzScrollValue < maxScroll then
                    horzScrollValue = horzScrollValue + 1
                    redrawElement(pianoRoll, horzScrollBar, playHeader)
                elseif direction == 1 and horzScrollValue > 0 then
                    horzScrollValue = horzScrollValue - 1
                    redrawElement(pianoRoll, horzScrollBar, playHeader)
                end
            end,
            onClick = function(sneak, x, y)
                if (type(sneak) == "number" and sneak == 1 or not sneak) then
                    local patLen = _G.globalCurrentSong.songOptions.patternLength or 4
                    local maxScroll = math.max(0, patLen - 5)
                    
                    if maxScroll > 0 then
                        local thumbWidth = math.max(10, math.floor(182 * (4 / patLen)))
                        local dragAreaWidth = 182 - thumbWidth
                        
                        local trackX = x - 6 - (thumbWidth / 2)
                        local ratio = math.max(0, math.min(1, trackX / dragAreaWidth))
                        
                        local newState = math.floor((ratio * maxScroll) + 0.5)
                        
                        if horzScrollValue ~= newState then
                            horzScrollValue = newState
                            redrawElement(pianoRoll, horzScrollBar, playHeader)
                        end
                    end
                end
            end,
            onDrag = function(x, y)
                if sharedTable.dragging.left then
                    local patLen = _G.globalCurrentSong.songOptions.patternLength or 4
                    local maxScroll = math.max(0, patLen - 5)
                    
                    if maxScroll > 0 then
                        local thumbWidth = math.max(10, math.floor(182 * (4 / patLen)))
                        local dragAreaWidth = 182 - thumbWidth
                        
                        local trackX = x - 6 - (thumbWidth / 2)
                        local ratio = math.max(0, math.min(1, trackX / dragAreaWidth))
                        
                        local newState = math.floor((ratio * maxScroll) + 0.5)
                        
                        if horzScrollValue ~= newState then
                            horzScrollValue = newState
                            redrawElement(pianoRoll, horzScrollBar, playHeader)
                        end
                    end
                end
            end,
            onRender = function(gpu)
                local patLen = _G.globalCurrentSong.songOptions.patternLength or 4
                local maxScroll = math.max(0, patLen - 5)
                
                local ratio = math.min(1, 5 / patLen)
                
                local thumbWidth = math.max(10, math.floor(182 * ratio))
                
                local pixelsToAdd = 0
                if maxScroll > 0 then
                    local dragAreaWidth = 182 - thumbWidth
                    pixelsToAdd = math.floor((dragAreaWidth / maxScroll) * horzScrollValue)
                else
                    horzScrollValue = 0 
                end
                
                gpu.filledRectangle(6 + pixelsToAdd, 102, thumbWidth, 5, colors.lc)
                gpu.filledRectangle(7 + pixelsToAdd, 103, math.max(1, thumbWidth - 2), 3, colors.bg)
            end
        }
    )
    -- PIANOROLL
    pianoRoll = baseUI.createButton(
        box2d.create({x = 5, y = 27}, {x = 175, y = 73}), 0, colors.dark20, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onClick = function(sneak, x, y)
                local operation = type(sneak) == "number" and (sneak == 1 and true or false) or not sneak

                if not _G.globalCurrentSong.patterns[sharedTable.patternSelected] then
                    _G.globalCurrentSong.patterns[sharedTable.patternSelected] = {}
                    local pattern = _G.globalCurrentSong.patterns[sharedTable.patternSelected]
                    for i = 1, _G.globalCurrentSong.songOptions.patternLength do
                        pattern[i] = {}
                        for sx = 1, 4 do
                            pattern[i][sx] = {}
                            for sy = 1, 25 do
                                pattern[i][sx][sy] = false
                            end
                        end
                    end
                end

                local relX = x - 5
                local relY = y - 28
                
                if relX >= 0 and relY >= 0 then
                    local barVisible = math.floor(relX / 34) + 1
                    local offsetX = relX % 34
                    
                    local step = math.floor(offsetX / 8)
                    if step > 3 then step = 3 end
                    
                    local rowVisible = math.floor(relY / 8)
                    if rowVisible > 8 then rowVisible = 8 end
                    
                    local targetBar = barVisible + horzScrollValue
                    local targetStep = step + 1
                    local targetRow = rowVisible + 1 + vertScrollValue

                    if not _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar] then
                        _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar] = {}

                        for sx = 1, 4 do
                            _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar][sx] = {}
                            for sy = 1, 25 do
                                _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar][sx][sy] = false
                            end
                        end
                    end
                    
                    if targetBar <= _G.globalCurrentSong.songOptions.patternLength and targetRow <= 25 then
                        _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar][targetStep][targetRow] = operation

                        if operation then
                            lastNotePlaced = math.max(0, 24 - math.min(targetRow-1, 24))

                            speakerLeft.playNote(_G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].instrument or "harp", _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft or 0.5, lastNotePlaced)
                            speakerRight.playNote(_G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].instrument or "harp", _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight or 0.5, lastNotePlaced)
                        end
                        redrawElement(pianoRoll, vertScrollBar, playHeader)
                    end
                end
            end,
            onDrag = function(x, y)
                if sharedTable.dragging.right then
                    local relX = x - 5
                    local relY = y - 28
                    
                    if relX >= 0 and relY >= 0 then
                        local barVisible = math.floor(relX / 34) + 1
                        local offsetX = relX % 34
                        
                        local step = math.floor(offsetX / 8)
                        if step > 3 then step = 3 end
                        
                        local rowVisible = math.floor(relY / 8)
                        if rowVisible > 8 then rowVisible = 8 end
                        
                        local targetBar = barVisible + horzScrollValue
                        local targetStep = step + 1
                        local targetRow = rowVisible + 1 + vertScrollValue

                        if _G.globalCurrentSong.patterns[sharedTable.patternSelected] and _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar] then
                            if targetBar <= _G.globalCurrentSong.songOptions.patternLength and targetRow <= 25 then
                                if _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar][targetStep][targetRow] == true then
                                    _G.globalCurrentSong.patterns[sharedTable.patternSelected][targetBar][targetStep][targetRow] = false
                                    redrawElement(pianoRoll, vertScrollBar, playHeader)
                                end
                            end
                        end
                    end
                end
            end,
            onScroll = function(direction)
                if direction == 1 and vertScrollValue < 16 then
                    vertScrollValue = vertScrollValue+1
                elseif direction == -1 and vertScrollValue > 0 then
                    vertScrollValue = vertScrollValue-1
                end
                redrawElement(pianoRoll, vertScrollBar, playHeader)
            end,
            onRender = function(gpu)
                -- key layout
                for i = 1, 9 do
                    local key = pianoLayout25[i+vertScrollValue] or 1
                    local color = key == 1 and colors.pianoWhite or colors.pianoBlack

                    gpu.filledRectangle(4, 28+((i-1)*8), 175, 7, color)
                end

                -- bar dividers
                for i = 1, math.min(5, _G.globalCurrentSong.songOptions.patternLength) do
                    gpu.filledRectangle(38+((i-1)*34), 28, 1, 71, colors.barDividers)
                end
                
                -- darkened key layout
                for i = 1, 9 do
                    local key = pianoLayout25[i+vertScrollValue] or 1
                    local color = key == 1 and colors.darkenColor(colors.pianoWhite, 10) or colors.darkenColor(colors.pianoBlack, 10)
                    local newX = 38+((math.min(4, _G.globalCurrentSong.songOptions.patternLength-1))*34)+1
                    
                    gpu.filledRectangle(newX, 28+((i-1)*8), 179-newX, 7, color)
                end
                
                -- notes
                local dimmedLc = colors.darkenColor(colors.lc, 5)

                if not _G.globalCurrentSong.patterns[sharedTable.patternSelected] then
                    for bar = 1, math.min(5, _G.globalCurrentSong.songOptions.patternLength) do
                        for x = 0, 3 do
                            for y = 0, 8 do
                                local dotX = (8+x*8)+(bar-1)*34
                                local dotY = 30+(8*y)

                                gpu.filledRectangle(dotX, dotY, 3, 3, colors.lc)
                                gpu.filledRectangle(dotX+1, dotY+1, 1, 1, dimmedLc)
                            end
                        end
                    end
                else
                    local pattern = _G.globalCurrentSong.patterns[sharedTable.patternSelected]

                    for bar = 1, math.min(5, _G.globalCurrentSong.songOptions.patternLength) do
                        local actualBar = bar + horzScrollValue
                        if pattern[actualBar] then
                            for px = 0, 3 do
                                for py = 0, 8 do
                                    local cell = pattern[actualBar][px+1][py+1+vertScrollValue]
                                    local dotX = (8+px*8)+(bar-1)*34
                                    local dotY = 30+(8*py)

                                    if cell then
                                        gpu.filledRectangle(dotX-1, dotY-1, 5, 5, colors.bc)
                                        gpu.filledRectangle(dotX, dotY, 3, 3, colors.darkerBc)
                                    else
                                        gpu.filledRectangle(dotX, dotY, 3, 3, colors.lc)
                                        gpu.filledRectangle(dotX+1, dotY+1, 1, 1, dimmedLc)
                                    end
                                end
                            end
                        else
                            for px = 0, 3 do
                                for py = 0, 8 do
                                    local dotX = (8+px*8)+(bar-1)*34
                                    local dotY = 30+(8*py)

                                    gpu.filledRectangle(dotX, dotY, 3, 3, colors.lc)
                                    gpu.filledRectangle(dotX+1, dotY+1, 1, 1, dimmedLc)
                                end
                            end
                        end
                    end
                end
            end
        }
    )

    playHeader = baseUI.createButton(
        box2d.create({x = 5, y = 19}, {x = 184, y = 7}), 0, colors.dark28, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onClick = function(sneak, x, y)
                if (type(sneak) == "number" and sneak == 1 or not sneak) then
                    local patLen = _G.globalCurrentSong.songOptions.patternLength or 4
                    local maxPos = math.min(20, patLen * 4)
                    local nearestPos = 1
                    local minDistance = 999
                    
                    for i = 1, maxPos do
                        local bar = math.floor((i - 1) / 4)
                        local step = (i - 1) % 4
                        local posX = 0
                        if step == 0 then posX = 4 + bar * 34
                        elseif step == 1 then posX = 13 + bar * 34
                        elseif step == 2 then posX = 21 + bar * 34
                        else posX = 29 + bar * 34 end
                        
                        local dist = math.abs(x - posX)
                        if dist < minDistance then
                            minDistance = dist
                            nearestPos = i
                        end
                    end
                    
                    if songPlayer.patternPlayHeadPosition ~= nearestPos then
                        songPlayer.patternPlayHeadPosition = nearestPos + horzScrollValue*4
                        redrawElement(pianoRoll, playHeader)
                    end
                end
            end,
            onDrag = function(x, y)
                if sharedTable.dragging.left then
                    local patLen = _G.globalCurrentSong.songOptions.patternLength or 4
                    local maxPos = math.min(20, patLen * 4)
                    local nearestPos = 1
                    local minDistance = 999
                    
                    for i = 1, maxPos do
                        local bar = math.floor((i - 1) / 4)
                        local step = (i - 1) % 4
                        local posX = 0
                        if step == 0 then posX = 4 + bar * 34
                        elseif step == 1 then posX = 13 + bar * 34
                        elseif step == 2 then posX = 21 + bar * 34
                        else posX = 29 + bar * 34 end
                        
                        local dist = math.abs(x - posX)
                        if dist < minDistance then
                            minDistance = dist
                            nearestPos = i
                        end
                    end
                    
                    if songPlayer.patternPlayHeadPosition ~= nearestPos then
                        songPlayer.patternPlayHeadPosition = nearestPos + horzScrollValue*4
                        redrawElement(pianoRoll, playHeader)
                    end
                end
            end,
            onRender = function(gpu)
                gpu.filledRectangle(4, 20, 1, 6, colors.barDividers)
                for i = 1, math.min(5, _G.globalCurrentSong.songOptions.patternLength) do
                    for m = 1, 3 do
                        gpu.filledRectangle((13+(m-1)*8)+(i-1)*34, 22, 1, 4, colors.barDividers)
                    end
                    gpu.filledRectangle(38+(i-1)*34, 20, 1, 6, colors.barDividers)
                end

                local bar = math.floor((songPlayer.patternPlayHeadPosition - 1) / 4)
                local step = (songPlayer.patternPlayHeadPosition - 1) % 4
                local headX = 0
                if step == 0 then headX = 4 + bar * 34
                elseif step == 1 then headX = 13 + bar * 34
                elseif step == 2 then headX = 21 + bar * 34
                else headX = 29 + bar * 34 end
                headX = headX-(horzScrollValue*34)
                
                if headX >= 4 and headX <= 173 then
                    if songPlayer.playing then
                        gpu.filledRectangle(headX, 19, 1, 80, colors.gc)
                    else
                        gpu.filledRectangle(headX, 19, 1, 80, colors.bc)
                    end
                end
            end
        }
    )

    instrument = baseUI.createButton(
        box2d.create({x = 21, y = 4}, {x = 86, y = 10}), 0.4, colors.bg, window, "Harp",
        colors.tc, colors.lc, nil,
        true,
        {
            onClick = function ()
                popupActive = true
                pianoRoll.interactable = false
                playHeader.interactable = false
                horzScrollBar.interactable = false
                vertScrollBar.interactable = false
                instrumentPopup.visible = true
                instrumentPopup.interactable = true
                redrawElement(instrument, instrumentPopup)        
            end
        }
    )

    instrumentPopup = baseUI.createButton(
        box2d.create({x = 21, y = 16}, {x = 86, y = 91}), 0.05, colors.bg, window, "",
        colors.tc, colors.fgg, nil,
        true,
        {
            onClick = function(sneak, clickX, clickY)
                if not clickX or not clickY then return end

                local startY = 18
                local rowHeight = 13
                local maxListY = startY + (7 * rowHeight)

                if clickY >= startY and clickY <= maxListY then
                    local relativeY = clickY - startY
                    local index = math.floor(relativeY / rowHeight)
                    
                    local currentInst = instruments[instrumentScroll + index + 1]
                    if not currentInst then return end

                    local selectStartY = startY + (index * rowHeight)
                    if clickX >= 23 and clickX <= 84 and clickY >= selectStartY and clickY <= (selectStartY + 10) then

                        if not _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected] then
                            _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected] = {
                                volumeLeft = 1,
                                volumeRight = 1,
                                instrument = "harp"
                            }
                        end
                        
                        _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].instrument = currentInst.id
                        instrument.t = currentInst.displayName
                        
                        popupActive = false
                        pianoRoll.interactable = true
                        playHeader.interactable = true
                        horzScrollBar.interactable = true
                        vertScrollBar.interactable = true
                        instrumentPopup.visible = false
                        instrumentPopup.interactable = false
                        
                        baseUI.setBackgroundToImage(gpu, "backgroun.png", window)
                        for _, button in ipairs(w.buttons) do
                            button.redraw()
                        end
                        for _, imageLabel in ipairs(w.imageLabels) do
                            imageLabel.redraw()
                        end
                        for _, textLabel in ipairs(w.textLabels) do
                            textLabel.redraw()
                        end

                        local instId = currentInst.id
                        if not songPlayer.playing then
                            speakerLeft.playNote(instId, _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft or 0.5, lastNotePlaced)
                            speakerRight.playNote(instId, _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight or 0.5, lastNotePlaced)
                        end
                        
                        window.sync()
                        gpu.sync()
                        return 
                    end

                    local playStartY = 19 + (index * rowHeight)
                    if clickX >= 88 and clickX <= 96 and clickY >= playStartY and clickY <= (playStartY + 8) then
                        
                        local instId = currentInst.id
                        speakerLeft.playNote(instId, _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft or 0.5, lastNotePlaced)
                        speakerRight.playNote(instId, _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight or 0.5, lastNotePlaced)
                        
                        return 
                    end
                end
            end,
            
            onRender = function(gpu)
                gpu.filledRectangle(99, 17, 7, 89, colors.fgg)
                gpu.filledRectangle(100, 18, 5, 87, colors.dark28)

                local pixelsToAdd = math.floor((67/9)*instrumentScroll)

                gpu.filledRectangle(100, 18+pixelsToAdd, 5, 20, colors.lc)
                gpu.filledRectangle(101, 19+pixelsToAdd, 3, 18, colors.fgg)

                for i = 0, 6 do
                    local currentInst = instruments[instrumentScroll + i + 1]
                    local instDisplayName = currentInst and currentInst.displayName or "?"
                    
                    baseUI.createButton(
                        box2d.create({x = 23, y = 18+(i*13)}, {x = 61, y = 10}), 0.4, colors.bg, window, instDisplayName,
                        colors.tc, colors.lc, nil,
                        true
                    )
                    
                    baseUI.createButton(
                        box2d.create({x = 88, y = 19+(i*13)}, {x = 8, y = 8}), 3, colors.gc, window, "P",
                        colors.tc, colors.darkerGc, nil,
                        true
                    )
                end
            end,
            
            onScroll = function(direction)
                if direction == -1 then
                    if instrumentScroll >= 1 then
                        instrumentScroll = instrumentScroll - 1
                        redrawElement(instrumentPopup)
                    end
                elseif direction == 1 then
                    if instrumentScroll < 9 then
                        instrumentScroll = instrumentScroll + 1
                        redrawElement(instrumentPopup)
                    end
                end
            end

        },
        false
    )
    instrumentPopup.interactable = false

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
        box2d.create({x = 4, y = 3}, {x = 12, y = 12}), "Images/General/play.png", gpu, window, 1, colors.darkenColor(colors.bg, 8)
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
    table.insert(w.buttons, pianoRoll)
    table.insert(w.buttons, vertScrollBar)
    table.insert(w.buttons, horzScrollBar)
    table.insert(w.buttons, optionButton)
    table.insert(w.buttons, playHeader)
    table.insert(w.buttons, instrument)
    table.insert(w.buttons, instrumentPopup)
    table.insert(w.buttons, volumeLeft)
    table.insert(w.buttons, volumeRight)
    table.insert(w.buttons, playPauseButton)
    table.insert(w.imageLabels, optionLabel)
    table.insert(w.imageLabels, playPauseLabel)
    table.insert(w.textLabels, volumeLabel)

    print("what")
   
    w.frame = 1
end

local lastPlayheadPosition = 1

function w.loop()
    if songPlayer then
        if songPlayer.patternPlayHeadPosition ~= lastPlayheadPosition then
            lastPlayheadPosition = songPlayer.patternPlayHeadPosition
            if popupActive then
                pianoRoll.redraw()
                playHeader.redraw()
                vertScrollBar.redraw()
                instrumentPopup.redraw()
            else
                pianoRoll.redraw()
                playHeader.redraw()
            end
        end
        if songPlayer.playing then
            if playPauseLabel.fn == "Images/General/play.png" then
                playPauseLabel.fn = "Images/General/pause.png"
                playPauseButton.redraw()
                playPauseLabel.redraw()
            end
        else
            if playPauseLabel.fn == "Images/General/pause.png" then
                playPauseLabel.fn = "Images/General/play.png"
                playPauseButton.redraw()
                playPauseLabel.redraw()
            end
        end

        w.window.sync()
        w.gpu.sync()
    end
end

function w.open()
    if not _G.globalCurrentSong.songOptions.patternLength then
        _G.globalCurrentSong.songOptions.patternLength = 4
    end

    songPlayer.playingOption = 1
    if songPlayer.playing then
        songPlayer.playing = false
        songPlayer.patternPlayHeadPosition = 1
    end

    if not _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected] then
        _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected] = {
            volumeLeft = 1,
            volumeRight = 1,
            instrument = "harp"
        }
    end

    instrument.t = idToName(_G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].instrument)
    instrument.redraw()
    
    if sharedTable then
        volumeLeft.t = string.format("%.1f", _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeLeft or 1):gsub("%.0$", "")
        volumeRight.t = string.format("%.1f", _G.globalCurrentSong.patternsOptions[sharedTable.patternSelected].volumeRight or 1):gsub("%.0$", "")

        patternDisplay.t = tostring(sharedTable.patternSelected)
        patternDisplay.redraw()
        pianoRoll.redraw()
        volumeLeft.redraw()
        volumeRight.redraw()
        vertScrollBar.redraw()
        horzScrollBar.redraw()
        playHeader.redraw()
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
            newPattern()
        end
    elseif char == "q" then
        speakerLeft.playNote("hat", 0.25, 18)
        speakerRight.playNote("hat", 0.25, 18)
        
        if sharedTable.patternSelected > 1 then
            sharedTable.patternSelected = sharedTable.patternSelected - 1

            patternDisplay.t = tostring(sharedTable.patternSelected)
            patternDisplay.redraw()
            newPattern()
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

function w.close()
    if songPlayer.playing then
        songPlayer.playing = false
        songPlayer.patternPlayHeadPosition = 1
    end

    if sharedTable and sharedTable.elementInFocus and diskReader.isDiskPresent() then
        if sharedTable.elementInFocus.unfocus then
            sharedTable.elementInFocus.unfocus()
        end
    end
end

return w