local w = {}
local box2d = require("Math/Box2d")
local colors = require("Misc/Colors")
local baseUI = require("BaseUI")

w.window = nil
w.buttons = {}
w.textLabels = {}
w.imageLabels = {}

local patternDisplay
local sharedTable
local diskReader

local bpm
local patternLength
local songLength
local songPlayer
local bpmLabel
local patternLengthLabel
local songLengthLabel 

function w.create(gpu, window, windows, sT, speakerLeft, speakerRight, dR, sP)
    w.window = window
    w.gpu = gpu
    baseUI.setBackgroundToImage(gpu, "backgroun.png", window)
    sharedTable = sT
    diskReader = dR
    songPlayer = sP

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
    

    local function redrawElement(element, element2)
        element.redraw()
        if element2 then
            element2.redraw()
        end
        window.sync()
        gpu.sync()
    end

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

    local title = baseUI.createTextLabel(
        box2d.create({x = 3, y = 3}, {x = 187, y = 11}), 0.3, colors.fgg, window, "Song Options",
        colors.tc, colors.bg
    )

    bpm = baseUI.createButton(
        box2d.create({x = 7, y = 29}, {x = 24, y = 14}), 0, colors.fgg, window, _G.globalCurrentSong.songOptions.bpm and tostring(_G.globalCurrentSong.songOptions.bpm) or "90",
        colors.tc, colors.bg, nil,
        true,
        {
             onClick = function(mouseButton) -- onClick
                if not _G.globalCurrentSong.songOptions.bpm then
                    _G.globalCurrentSong.songOptions.bpm = 90
                end 
                if mouseButton == 1 then
                    speakerLeft.playNote("hat", 0.25, 19)
                    speakerRight.playNote("hat", 0.25, 19)
                    
                    bpm.t = "-"
                    redrawElement(bpm, bpmLabel)
                end
            end,
            onScroll = function(direction) -- onScroll
                if not _G.globalCurrentSong.songOptions.bpm then
                    _G.globalCurrentSong.songOptions.bpm = 90
                end 
            
                if direction == -1 then
                    if _G.globalCurrentSong.songOptions.bpm < 999 then
                        speakerLeft.playNote("hat", 0.25, 20)
                        speakerRight.playNote("hat", 0.25, 20)

                        _G.globalCurrentSong.songOptions.bpm = _G.globalCurrentSong.songOptions.bpm + 1

                        bpm.t = tostring(_G.globalCurrentSong.songOptions.bpm)
                        redrawElement(bpm, bpmLabel)
                    end
                elseif direction == 1 then
                    if _G.globalCurrentSong.songOptions.bpm > 1 then
                        speakerLeft.playNote("hat", 0.25, 18)
                        speakerRight.playNote("hat", 0.25, 18)

                        _G.globalCurrentSong.songOptions.bpm = _G.globalCurrentSong.songOptions.bpm - 1

                        bpm.t = tostring(_G.globalCurrentSong.songOptions.bpm)
                        redrawElement(bpm, bpmLabel)
                    end
                end
            end,
            onUnfocus = function() -- unfocus
                if not _G.globalCurrentSong.songOptions.bpm then
                    _G.globalCurrentSong.songOptions.bpm = 90
                end 
            
                local input = tonumber(bpm.t)

                if input and input >= 1 and input <= 999 then
                    _G.globalCurrentSong.songOptions.bpm = input
                    speakerLeft.playNote("pling", 0.3, 13)
                    speakerRight.playNote("pling", 0.4, 13)
                else
                    speakerLeft.playNote("banjo", 0.3, 15)
                    speakerRight.playNote("banjo", 0.3, 13)
                end

                bpm.t = tostring(_G.globalCurrentSong.songOptions.bpm)
                redrawElement(bpm, bpmLabel)
            end,
            onKeyTyped = function(keyId) -- keyTyped
                if keyId >= 48 and keyId <= 58 then
                    local number = (keyId == 48 and 0) or (keyId - 48)

                    if bpm.t == "-" then
                        bpm.t = tostring(number) 
                    elseif string.len(bpm.t) < 3 then
                        bpm.t = bpm.t .. tostring(number)
                    end
                    redrawElement(bpm, bpmLabel)
                end
                
                if keyId == 259 then
                    if bpm.t ~= "-" then
                        local text = bpm.t

                        if string.len(text) == 1 then
                            bpm.t = "-"
                        else
                            text = string.sub(text, 1, string.len(text)-1)
                            bpm.t = text
                        end

                        redrawElement(bpm, bpmLabel)
                    end
                end
            end
        }
    )

    bpmLabel = baseUI.createTextLabel(
        box2d.create({x = 4, y = 19}, {x = 30, y = 10}), 0, colors.fgg, window, "BPM",
        colors.tc, colors.lc
    )

    patternLength = baseUI.createButton(
        box2d.create({x = 51, y = 29}, {x = 24, y = 14}), 0, colors.fgg, window, _G.globalCurrentSong.songOptions.patternLength and tostring(_G.globalCurrentSong.songOptions.patternLength) or "4",
        colors.tc, colors.bg, nil, true,
        {
            onClick = function(mouseButton) -- onClick
                if not _G.globalCurrentSong.songOptions.patternLength then
                    _G.globalCurrentSong.songOptions.patternLength = 4
                end
                if mouseButton == 1 then
                    speakerLeft.playNote("hat", 0.25, 19)
                    speakerRight.playNote("hat", 0.25, 19)
                    
                    patternLength.t = "-"
                    redrawElement(patternLength, patternLengthLabel)
                end
            end,
            onScroll = function(direction) -- onScroll
                if not _G.globalCurrentSong.songOptions.patternLength then
                    _G.globalCurrentSong.songOptions.patternLength = 4
                end
            
                if direction == -1 then
                    if _G.globalCurrentSong.songOptions.patternLength < 16 then
                        speakerLeft.playNote("hat", 0.25, 20)
                        speakerRight.playNote("hat", 0.25, 20)

                        _G.globalCurrentSong.songOptions.patternLength = _G.globalCurrentSong.songOptions.patternLength + 1

                        patternLength.t = tostring(_G.globalCurrentSong.songOptions.patternLength)
                        redrawElement(patternLength, patternLengthLabel)
                    end
                elseif direction == 1 then
                    if _G.globalCurrentSong.songOptions.patternLength > 1 then
                        speakerLeft.playNote("hat", 0.25, 18)
                        speakerRight.playNote("hat", 0.25, 18)

                        _G.globalCurrentSong.songOptions.patternLength = _G.globalCurrentSong.songOptions.patternLength - 1

                        patternLength.t = tostring(_G.globalCurrentSong.songOptions.patternLength)
                        redrawElement(patternLength, patternLengthLabel)
                    end
                end
            end,
            onUnfocus = function() -- unfocus
                local input = tonumber(patternLength.t)

                if input and input >= 1 and input <= 16 then
                    _G.globalCurrentSong.songOptions.patternLength = input
                    speakerLeft.playNote("pling", 0.3, 13)
                    speakerRight.playNote("pling", 0.4, 13)
                else
                    speakerLeft.playNote("banjo", 0.3, 15)
                    speakerRight.playNote("banjo", 0.3, 13)
                end

                patternLength.t = tostring(_G.globalCurrentSong.songOptions.patternLength)
                redrawElement(patternLength, patternLengthLabel)
            end,
            onKeyTyped = function(keyId) -- keyTyped
                if keyId >= 48 and keyId <= 58 then
                    local number = (keyId == 48 and 0) or (keyId - 48)

                    if patternLength.t == "-" then
                        patternLength.t = tostring(number) 
                    elseif string.len(patternLength.t) < 3 then
                        patternLength.t = patternLength.t .. tostring(number)
                    end
                    redrawElement(patternLength, patternLengthLabel)
                end
                
                if keyId == 259 then
                    if patternLength.t ~= "-" then
                        local text = patternLength.t

                        if string.len(text) == 1 then
                            patternLength.t = "-"
                        else
                            text = string.sub(text, 1, string.len(text)-1)
                            patternLength.t = text
                        end

                        redrawElement(patternLength, patternLengthLabel)
                    end
                end
            end
        }
    )

    patternLengthLabel = baseUI.createTextLabel(
        box2d.create({x = 38, y = 19}, {x = 51, y = 10}), 0, colors.fgg, window, "pat len",
        colors.tc, colors.lc
    )

    songLength = baseUI.createButton(
        box2d.create({x = 108, y = 29}, {x = 24, y = 14}), 0, colors.fgg, window, "12",
        colors.tc, colors.bg, nil,
        true,
        {
            onClick = function(mouseButton) -- onClick
                if not _G.globalCurrentSong.songOptions.songLength then
                    _G.globalCurrentSong.songOptions.songLength = 4
                end
                if mouseButton == 1 then
                    speakerLeft.playNote("hat", 0.25, 19)
                    speakerRight.playNote("hat", 0.25, 19)
                    
                    songLength.t = "-"
                    redrawElement(songLength, songLengthLabel)
                end
            end,
            onScroll = function(direction) -- onScroll
                if not _G.globalCurrentSong.songOptions.songLength then
                    _G.globalCurrentSong.songOptions.songLength = 4
                end
            
                if direction == -1 then
                    if _G.globalCurrentSong.songOptions.songLength < 32 then
                        speakerLeft.playNote("hat", 0.25, 20)
                        speakerRight.playNote("hat", 0.25, 20)

                        _G.globalCurrentSong.songOptions.songLength = _G.globalCurrentSong.songOptions.songLength + 1

                        songLength.t = tostring(_G.globalCurrentSong.songOptions.songLength)
                        redrawElement(songLength, songLengthLabel)
                    end
                elseif direction == 1 then
                    if _G.globalCurrentSong.songOptions.songLength > 1 then
                        speakerLeft.playNote("hat", 0.25, 18)
                        speakerRight.playNote("hat", 0.25, 18)

                        _G.globalCurrentSong.songOptions.songLength = _G.globalCurrentSong.songOptions.songLength - 1

                        songLength.t = tostring(_G.globalCurrentSong.songOptions.songLength)
                        redrawElement(songLength, songLengthLabel)
                    end
                end
            end,
            onUnfocus = function() -- unfocus
                local input = tonumber(songLength.t)

                if input and input >= 1 and input <= 32 then
                    _G.globalCurrentSong.songOptions.songLength = input
                    speakerLeft.playNote("pling", 0.3, 13)
                    speakerRight.playNote("pling", 0.4, 13)
                else
                    speakerLeft.playNote("banjo", 0.3, 15)
                    speakerRight.playNote("banjo", 0.3, 13)
                end

                songLength.t = tostring(_G.globalCurrentSong.songOptions.songLength)
                redrawElement(songLength, songLengthLabel)
            end,
            onKeyTyped = function(keyId) -- keyTyped
                if keyId >= 48 and keyId <= 58 then
                    local number = (keyId == 48 and 0) or (keyId - 48)

                    if songLength.t == "-" then
                        songLength.t = tostring(number) 
                    elseif string.len(songLength.t) < 3 then
                        songLength.t = songLength.t .. tostring(number)
                    end
                    redrawElement(songLength, songLengthLabel)
                end
                
                if keyId == 259 then
                    if songLength.t ~= "-" then
                        local text = songLength.t

                        if string.len(text) == 1 then
                            songLength.t = "-"
                        else
                            text = string.sub(text, 1, string.len(text)-1)
                            songLength.t = text
                        end

                        redrawElement(songLength, songLengthLabel)
                    end
                end
            end
        }
    )

    songLengthLabel = baseUI.createTextLabel(
        box2d.create({x = 93, y = 19}, {x = 57, y = 10}), 0, colors.fgg, window, "song len",
        colors.tc, colors.lc
    )
    
        -- seperators
    table.insert(w.textLabels, baseUI.createTextLabel(
        box2d.create({x = 4, y = 109}, {x = 186, y = 1}), 0, colors.lc, window, "",
        colors.tc, colors.black
    ))

    table.insert(w.buttons, songEditButton)
    table.insert(w.buttons, patternEditButton)
    table.insert(w.buttons, patternPlus)
    table.insert(w.buttons, patternMinus)
    table.insert(w.buttons, patternDisplay)
    table.insert(w.textLabels, title)
    table.insert(w.buttons, bpm)
    table.insert(w.textLabels, bpmLabel)
    table.insert(w.buttons, patternLength)
    table.insert(w.textLabels, patternLengthLabel)
    table.insert(w.buttons, songLength)
    table.insert(w.textLabels, songLengthLabel)
end

function w.open()
    if not _G.globalCurrentSong.songOptions.patternLength then
        _G.globalCurrentSong.songOptions.patternLength = 4
    end
    if not _G.globalCurrentSong.songOptions.bpm then
        _G.globalCurrentSong.songOptions.bpm = 90
    end
    if not _G.globalCurrentSong.songOptions.songLength then
        _G.globalCurrentSong.songOptions.songLength = 12
    end
    if not _G.globalCurrentSong.songOptions.songName then
        _G.globalCurrentSong.songOptions.songName = diskReader.getDiskLabel() or "Song Name"
    end

    bpm.t = string.format("%.0f", _G.globalCurrentSong.songOptions.bpm)
    patternLength.t = string.format("%.0f", _G.globalCurrentSong.songOptions.patternLength)
    songLength.t = string.format("%.0f", _G.globalCurrentSong.songOptions.songLength)

    bpm.redraw()
    patternLength.redraw()
    songLength.redraw()
    bpmLabel.redraw()
    patternLengthLabel.redraw()
    songLengthLabel.redraw()

    if sharedTable then
        patternDisplay.t = tostring(sharedTable.patternSelected)
        patternDisplay.redraw()
        w.window.sync()
        w.gpu.sync()
    end
end

function w.disk()
    bpm.t = string.format("%.0f", _G.globalCurrentSong.songOptions.bpm)
    patternLength.t = string.format("%.0f", _G.globalCurrentSong.songOptions.patternLength)
    songLength.t = string.format("%.0f", _G.globalCurrentSong.songOptions.songLength)

    bpm.redraw()
    patternLength.redraw()
    songLength.redraw()
    bpmLabel.redraw()
    patternLengthLabel.redraw()
    songLengthLabel.redraw()

    if sharedTable then
        patternDisplay.t = tostring(sharedTable.patternSelected)
        patternDisplay.redraw()
        w.window.sync()
        w.gpu.sync()
    end
end

function w.close()
    if sharedTable and sharedTable.elementInFocus and diskReader.isDiskPresent() then
        if sharedTable.elementInFocus.unfocus then
            sharedTable.elementInFocus.unfocus()
        end
    end
end

return w