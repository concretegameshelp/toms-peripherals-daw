local gpu = peripheral.find("tm_gpu")
local diskReader = peripheral.find("drive")
local speakerLeft = peripheral.wrap("speaker_0")
local speakerRight = peripheral.wrap("speaker_1")

local box2d = require("Math/Box2d")
local vectorMath = require("Math/VectorMath")
local baseUI = require("BaseUI")
local colors = require("Misc/Colors")

_G.globalCurrentSong = {
    songOptions = {
        songName = "Song Name",
        bpm = 90,
        patternLength = 4,
        songLength = 12
    },
    patterns = {},
    patternsOptions = {},
    song = {}
}

-- windows
local floppyDisk = require("Windows/FloppyDisk")
local songEdit = require("Windows/SongEdit")
local pianoRoll = require("Windows/PianoRoll")
local songOptions = require("Windows/SongOptions")

local shiftHeld = false

local sharedTable = {
    patternSelected = 1,
    elementInFocus = nil,
    dragging = {
        left = false,
        right = false
    }
}

_G.globalCurrentWindow = {}
currentWindow = _G.globalCurrentWindow


currentSong = _G.globalCurrentSong

local dragTicks = 0

local coroutines = {}

local windows = {
    floppyDisk = nil,
    songEdit = nil,
    pianoRoll = nil,
    songOptions = nil
}

local songPlayer = require("Sound/SongPlayer")

-- disk stuff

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

local function autoSaveLoop()
    while true do
        os.sleep(60)

        if currentWindow ~= windows.floppyDisk then
            saveDiskData()
        end
    end
end

local function loadDisk()
    if not diskReader.hasData() or not diskReader.getMountPath() then return end

    local filePath = fs.combine(diskReader.getMountPath(), "data.lua")
    local isValid = false

    if fs.exists(filePath) then
        local success, diskTable = pcall(dofile, filePath)
        
        if success and type(diskTable) == "table" and diskTable.songOptions and diskTable.patterns and diskTable.song and diskTable.patternsOptions then
            _G.globalCurrentSong.songOptions = diskTable.songOptions
            _G.globalCurrentSong.patterns = diskTable.patterns
            _G.globalCurrentSong.song = diskTable.song
            _G.globalCurrentSong.patternsOptions = diskTable.patternsOptions
            isValid = true

            for _, window in pairs(windows) do
                if window.disk then
                    window.disk()
                end
            end
        end
    end

    if not isValid then
        _G.globalCurrentSong = {
            songOptions = { songName = "Song Name", bpm = 90, patternLength = 4, songLength = 12 },
            patterns = {},
            patternsOptions = {},
            song = {}
        }
        saveDiskData()
    end

    currentSong = _G.globalCurrentSong

    speakerLeft.playNote("pling", 0.5, 24)
    speakerRight.playNote("pling", 0.5, 24)

    currentWindow = windows.songEdit
    _G.globalCurrentWindow = currentWindow

    if currentWindow.open then
        currentWindow.open()
    end

    currentWindow.window.sync()
    gpu.sync()
end

local function songPlayerInit()
    songPlayer.init(speakerLeft, speakerRight, sharedTable)
end

-- ui stuff

local function loadingBarAnim()
    while true do
        if currentWindow == windows.floppyDisk then
            if currentWindow.frame < 8 then
                currentWindow.frame = currentWindow.frame + 1
            else

                currentWindow.frame = 1
            end

            baseUI.setBackgroundToImage(gpu, "backgroun.png", currentWindow.window, currentWindow.imageLabels[1].b)
            baseUI.createImageLabel(
                box2d.create({x = 71, y = 57}, {x = 50, y = 40}),
                "Images/LoadingBar/frame"..currentWindow.frame..".png",
                gpu,
                currentWindow.window
            )
            windows.floppyDisk.window.sync()
            gpu.sync()
        end
        sleep(0.1)
    end
end

local function animationInit()
    while true do
        if #coroutines~=0 then
            for i=#coroutines,1,-1 do
                local c = coroutines[i].co

                local success, err = coroutine.resume(c)
                if not success then
                    print("COROUTINE ERROR:", err)
                    table.remove(coroutines, i)
                elseif coroutine.status(c) == "dead" then
                    if coroutines[i].done then
                        c = nil
                        if coroutines[i].onClick then
                            coroutines[i].onClick(coroutines[i].sneak)
                        end
                        table.remove(coroutines, i)
                    end
                end
            end
        end

        sleep(0.05)
    end
end

local function windowLoop()
    while true do
        if currentWindow and currentWindow.loop then
            currentWindow.loop()
        end
        os.sleep(0.05)
    end
end

local function graphicalInit()
    gpu.refreshSize()
    gpu.setSize(64)
    gpu.setFont("ascii")
    gpu.sync()

    -- FloppyDisk window
    local floppyDiskWindow = gpu.createWindow(0, 0, 192, 128)
    floppyDisk.create(gpu, floppyDiskWindow, windows)
    windows.floppyDisk = floppyDisk

    -- song edit window
    local songEditWindow = gpu.createWindow(0, 0, 192, 128)
    songEdit.create(gpu, songEditWindow, windows, sharedTable, speakerLeft, speakerRight, diskReader, songPlayer)
    windows.songEdit = songEdit

    -- piano roll window
    local pianoRollWindow = gpu.createWindow(0, 0, 192, 128)
    pianoRoll.create(gpu, pianoRollWindow, windows, sharedTable, speakerLeft, speakerRight, diskReader, songPlayer)
    windows.pianoRoll = pianoRoll

    -- song options window
    local songOptionsWindow = gpu.createWindow(0, 0, 192, 128)
    songOptions.create(gpu, songOptionsWindow, windows, sharedTable, speakerLeft, speakerRight, diskReader, songPlayer)
    windows.songOptions = songOptions

    -- Set inital window
    currentWindow = floppyDisk
    _G.globalCurrentWindow = currentWindow
    floppyDiskWindow.sync()
    gpu.sync()

    if diskReader.hasData() then
        loadDisk()
    end

    print("got past")

    -- input loop
    while true do
        local e, p, x, y, sneak = os.pullEvent()

        currentWindow = _G.globalCurrentWindow

        if (e == "tm_monitor_touch") or (e == "tm_monitor_mouse_click") then
            local oldElementInFocus = sharedTable.elementInFocus

            sharedTable.elementInFocus = nil

            for _, b in ipairs(currentWindow.buttons) do
                if b.b.pointInBox({x = x, y = y}) and not b.animInProgress and b.interactable then
                    local cW = currentWindow.window

                    if not b.notAnim then
                        baseUI.setBackgroundToImage(gpu, "backgroun.png", cW, b.b.expand(1))

                        local d = false
                        local cTable = {co = nil, done = d, onClick = b.click, sneak = sneak}

                        local c = coroutine.create(function()
                            b.animInProgress = true
                            baseUI.createButton((b.b.expand(-1)),b.r,b.c,cW,b.t,b.tc,b.sc)
                            cW.sync()
                            gpu.sync()
                            coroutine.yield()

                            baseUI.setBackgroundToImage(gpu, "backgroun.png", cW, b.b)
                            baseUI.createButton(b.b.expand(-2),b.r,b.c,cW,b.t,b.tc,b.sc)
                            cW.sync()
                            gpu.sync()
                            coroutine.yield()

                            baseUI.setBackgroundToImage(gpu, "backgroun.png", cW, b.b)
                            baseUI.createButton(b.b.expand(-1),b.r,b.c,cW,b.t,b.tc,b.sc)
                            cW.sync()
                            gpu.sync()
                            coroutine.yield()

                            baseUI.setBackgroundToImage(gpu, "backgroun.png", cW, b.b.expand(2))
                            baseUI.createButton(b.b.expand(1),b.r,b.c,cW,b.t,b.tc,b.sc)
                            cW.sync()
                            gpu.sync()
                            coroutine.yield()

                            baseUI.setBackgroundToImage(gpu, "backgroun.png", cW, b.b.expand(3))
                            baseUI.createButton(b.b,b.r,b.c,cW,b.t,b.tc,b.sc)
                            cW.sync()
                            gpu.sync()
                            cTable.done = true
                            b.animInProgress = false
                        end)

                        cTable.co = c

                        table.insert(coroutines, cTable)
                    else
                        if b.click then
                            b.click(sneak, x, y)
                        end
                    end

                    if e == "tm_monitor_mouse_click" then
                        dragTicks = 0
                        
                        if sneak == 1 then
                            sharedTable.elementInFocus = b
                            sharedTable.dragging.left = true
                        elseif sneak == 2 then
                            sharedTable.elementInFocus = b
                            sharedTable.dragging.right = true
                        end
                    end
                end
            end

            if oldElementInFocus and (oldElementInFocus ~= sharedTable.elementInFocus) then
                if oldElementInFocus.unfocus then
                    oldElementInFocus.unfocus()
                end
            end
        
        elseif e == "tm_monitor_mouse_up" then
            if sneak == 1 then
                sharedTable.dragging.left = false
            elseif sneak == 2 then
                sharedTable.dragging.right = false
            end
        elseif e == "tm_monitor_mouse_drag" then
            if sharedTable.elementInFocus and sharedTable.elementInFocus.drag and sharedTable.elementInFocus.interactable then
                if dragTicks >= 2 then
                    sharedTable.elementInFocus.drag(x, y)
                end
            end
        elseif e == "tm_monitor_mouse_scroll" then
            for _, b in ipairs(currentWindow.buttons) do
                if b.b.pointInBox({x = x, y = y}) and not b.animInProgress and b.interactable then
                    if b.scroll then
                        b.scroll(sneak, x, y)
                    end
                end
            end
        elseif e == "tm_keyboard_key" then
            if x == 340 then
                shiftHeld = true
            end

            if sharedTable.elementInFocus and sharedTable.elementInFocus.keyTyped then
                sharedTable.elementInFocus.keyTyped(x, shiftHeld)
            end

            if x == 257 and sharedTable.elementInFocus and sharedTable.elementInFocus.unfocus then
                sharedTable.elementInFocus.unfocus()
                sharedTable.elementInFocus = nil
            end
        elseif e == "tm_keyboard_char" then
            if currentWindow and currentWindow.char then
                currentWindow.char(x)
            end
        elseif e == "tm_keyboard_key_up" then
            if x == 340 then
                shiftHeld = false
            end
        elseif e == "disk" then
            if currentWindow.processing then goto continue end
            loadDisk()

        elseif e == "disk_eject" then
            if currentWindow.processing then goto continue end

            _G.globalCurrentWindow = windows.floppyDisk
            currentWindow = _G.globalCurrentWindow
            currentWindow.window.sync()
            gpu.sync()

            sharedTable.patternSelected = 1

            speakerLeft.playNote("pling", 0.5, 16)
            speakerRight.playNote("pling", 0.5, 16)

            currentSong.songOptions = nil
            currentSong.patterns = nil
            currentSong.song = nil

            if currentWindow.close then
                currentWindow.close()
            end
        elseif e == "floppyDisk" then
            
            _G.globalCurrentWindow = windows.floppyDisk
            currentWindow = _G.globalCurrentWindow
            currentWindow.window.sync()
            gpu.sync()

            sharedTable.patternSelected = 1

            speakerLeft.playNote("pling", 0.5, 16)
            speakerRight.playNote("pling", 0.5, 16)

            currentSong.songOptions = nil
            currentSong.patterns = nil
            currentSong.song = nil

            if currentWindow.close then
                currentWindow.close()
            end
        end
        ::continue::
        if sharedTable.dragging.left or sharedTable.dragging.right then
            dragTicks = dragTicks+1
        end
    end
end

parallel.waitForAny(graphicalInit, windowLoop, animationInit, loadingBarAnim, songPlayerInit, autoSaveLoop)