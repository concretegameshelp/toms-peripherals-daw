local w = {}

local box2d = require("Math/Box2d")
local colors = require("Misc/Colors")
local baseUI = require("BaseUI")

w.window = nil
w.buttons = {}
w.textLabels = {}
w.imageLabels = {}
w.animatedLabels = {}
w.closestPlayerEvent = nil
w.open = nil
w.close = nil
w.frame = 1

currentWindow = _G.globalCurrentWindow

function w.create(gpu, window, windows)
    w.window = window

    baseUI.setBackgroundToImage(gpu, "backgroun.png", window)

    floppyDiskText = baseUI.createTextLabel(
        box2d.create({x = 10, y = 32}, {x = 176, y = 15}),
        8,
        colors.fgg,
        window,
        "Insert your song...",
        colors.tc
    )

    local loadingCircle = baseUI.createImageLabel(
        box2d.create({x = 71, y = 57}, {x = 50, y = 40}),
        "Images/LoadingBar/frame1.png",
        gpu,
        window
    )

    table.insert(w.textLabels, floppyDiskText)
    table.insert(w.imageLabels, loadingCircle)
    w.frame = 1
end

return w