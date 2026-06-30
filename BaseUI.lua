local t = {}

local imageHelper = require("Misc/ImageHelper")

t.cachedImages = {}

-- Helper functions
function t.fitFontSizeForText(gpu, text, maxWidth, maxHeight)
    -- Start with font size based on box height (maxHeight)
    local fontSize = maxHeight / 8
    if fontSize < 1 then fontSize = 1 end

    -- Reduce fontSize until text length fits in maxWidth or minimum font size reached
    while gpu.getTextLength(text, fontSize, 1) > maxWidth and fontSize > 1 do
        fontSize = fontSize - 1
    end

    return fontSize
end

local function clamp(value, min, max)
  if value < min then return min end
  if value > max then return max end
  return value
end

local function lerp(a, b, t)
  return a + (b - a) * t
end

function t.setBackgroundToImage(gpu, filename, window, box2d)
    local cachedImage = nil

    for _, cache in ipairs(t.cachedImages) do
        if cache.fname == filename then
            cachedImage = cache.img
            cachedPix = cache.pix
        end
    end

    local image = nil

    if not cachedImage then
        image = gpu.decodeImage(table.unpack(imageHelper.readFileBytes(filename)))
        if not image then
            error("ERROR: Failed to decode image from file: " .. filename)
        end

        table.insert(t.cachedImages, {fname = filename, img = image, pix = pixels})
    else
        image = cachedImage
    end

    if box2d then
        local origWidth, origHeight = image:getWidth(), image:getHeight()

        local cropX = math.max(1, math.min(origWidth, box2d.position.x))
        local cropY = math.max(1, math.min(origHeight, box2d.position.y))
        local cropWidth = math.min(box2d.size.x, origWidth - cropX + 1)
        local cropHeight = math.min(box2d.size.y, origHeight - cropY + 1)

        local cropped = gpu.newImage(cropWidth, cropHeight)

        for y = -1, cropHeight - 2 do
            for x = -1, cropWidth - 2 do
                local color = image.getRGB((cropX - 1 + x), (cropY - 1 + y))
                cropped.setRGB(x, y, color)
            end
        end

        if window then
            window.drawImage(box2d.position.x, box2d.position.y, cropped.ref())
        else
            gpu.drawImage(box2d.position.x, box2d.position.y, cropped.ref())
        end

        cropped:free()
    else
        if window then
            window.drawImage(1, 1, image.ref())
        else
            gpu.drawImage(1, 1, image.ref())
        end
    end
end


local function filledRoundedRect(gpu, x, y, w, h, r, color)
    gpu.filledRectangle(
        x + r,
     y,
      w - 2*r,
       h,
        color)
    gpu.filledRectangle(x, y + r, r, h - 2*r, color)
    gpu.filledRectangle(x + w - r, y + r, r, h - 2*r, color)

    for dx = 0, r-1 do
        for dy = 0, r-1 do
            if (dx*dx + dy*dy) <= (r * r) then
                gpu.filledRectangle(x + r - dx - 1, y + r - dy - 1, 1, 1, color)
                gpu.filledRectangle(x + w - r + dx, y + r - dy - 1, 1, 1, color)
                gpu.filledRectangle(x + r - dx - 1, y + h - r + dy, 1, 1, color)
                gpu.filledRectangle(x + w - r + dx, y + h - r + dy, 1, 1, color)
            end
        end
    end
end

local function roundedRectStroke(gpu, x, y, w, h, r, color)
    gpu.line(x + r, y, x + w - r - 1, y, color)
    gpu.line(x + r, y + h - 1, x + w - r - 1, y + h - 1, color)
    gpu.line(x, y + r, x, y + h - r - 1, color)
    gpu.line(x + w - 1, y + r, x + w - 1, y + h - r - 1, color)

    for dx = 0, r-1 do
        for dy = 0, r-1 do
            local distSq = dx*dx + dy*dy
            if distSq >= (r-1.5)*(r-1.5) and distSq <= r*r then
                gpu.filledRectangle(x + r - dx - 1, y + r - dy - 1, 1, 1, color)
                gpu.filledRectangle(x + w - r + dx, y + r - dy - 1, 1, 1, color)
                gpu.filledRectangle(x + r - dx - 1, y + h - r + dy, 1, 1, color)
                gpu.filledRectangle(x + w - r + dx, y + h - r + dy, 1, 1, color)
            end
        end
    end
end

function t.createImageLabel(box, filename, gpu, window, scale, color)
    scale = scale or 1
    assert(scale >= 1 and math.floor(scale) == scale, "Scale must be a whole number >= 1")

    local cachedImage = nil
    local cachedPix = nil

    for _, cache in ipairs(t.cachedImages) do
        if cache.fname == filename then
            cachedImage = cache.img
            cachedPix = cache.pix
            break
        end
    end

    if color then
        gpu.filledRectangle(box.position.x, box.position.y, box.size.x, box.size.y, color)
    end

    local image = nil
    local pixels = nil

    if not cachedImage then
        image = gpu.decodeImage(table.unpack(imageHelper.readFileBytes(filename)))
        if not image then
            error("ERROR: Failed to decode image from file: " .. filename)
        end

        pixels = {image.getAsBuffer()}
        table.insert(t.cachedImages, {fname = filename, img = image, pix = pixels})
    else
        image = cachedImage
        pixels = cachedPix
    end

    local gpuWidth, gpuHeight = window.getSize()
    local width, height = image:getWidth(), image:getHeight()

    for y = 1, height do
        for x = 1, width do
            local pixelIndex = x + width * (y - 1)
            local pixel = pixels[pixelIndex]
            local alpha = math.floor(pixel / 0x1000000)
            if alpha ~= 0 then
                for sy = 0, scale - 1 do
                    for sx = 0, scale - 1 do
                        local drawX = box.position.x + (x - 1) * scale + sx
                        local drawY = box.position.y + (y - 1) * scale + sy

                        if drawX >= 1 and drawX <= gpuWidth and drawY >= 1 and drawY <= gpuHeight then
                            if window then
                                window.filledRectangle(drawX, drawY, 1, 1, pixel)
                            else
                                gpu.filledRectangle(drawX, drawY, 1, 1, pixel)
                            end
                        end
                    end
                end
            end
        end
    end

    local obj = {
        b = box,
        fn = filename,
        scale = scale
    }
    obj.redraw = function()
        t.createImageLabel(obj.b, obj.fn, gpu, window, obj.scale, color)
    end
    return obj
end


function t.createTextLabel(box, radius, color, gpu, text, textColor, strokeColor, option)
    if not gpu then
        print("WARNING: No window/gpu provided, not creating textlabel")
        return
    end
    local w, h = gpu.getSize()
    if box.position.x < 0 or box.position.y < 0 or box.position.x + box.size.x > w or box.position.y + box.size.y > h then
        print("ERROR: Textlabel out of bounds")
        return
    end

    local clampedRadius = clamp(radius or 0, 0, 6)
    local maxRadiusInPixels = math.floor(math.min(box.size.x, box.size.y) / 1.5)
    local pixelRadius = math.floor(clampedRadius * 2 * maxRadiusInPixels)
    pixelRadius = math.min(pixelRadius, maxRadiusInPixels)

    if not option then
        if pixelRadius > 0 then
            filledRoundedRect(gpu, box.position.x, box.position.y, box.size.x, box.size.y, pixelRadius, color)
        else
            gpu.filledRectangle(box.position.x, box.position.y, box.size.x, box.size.y, color)
        end
    end

    if text then
        local maxTextWidth = box.size.x
        local maxTextHeight = box.size.y

        local fontSize = t.fitFontSizeForText(gpu, text, maxTextWidth, maxTextHeight)

        gpu.drawText(
            (box.position.x + (box.size.x / 2)) - (gpu.getTextLength(text, fontSize, 1) / 2),
            box.position.y + (box.size.y / 2) - ((7 * (math.floor(fontSize))) / 2),
            text,
            textColor,
            color,
           fontSize,
            1
        )
    end

    if strokeColor and ((not option) or option == 0) then
        if pixelRadius > 0 then
            roundedRectStroke(gpu, box.position.x - 1, box.position.y - 1, box.size.x + 2, box.size.y + 2, pixelRadius, strokeColor)
        else
            gpu.rectangle(box.position.x - 1, box.position.y - 1, box.size.x + 2, box.size.y + 2, strokeColor)
        end
    end

    local obj = {
        b = box,
        r = radius,
        c = color,
        t = text,
        tc = textColor,
        sc = strokeColor,
        o = option
    }
    obj.redraw = function()
        t.createTextLabel(obj.b, obj.r, obj.c, gpu, obj.t, obj.tc, obj.sc, obj.o)
    end
    return obj
end


function t.createButton(box, radius, color, gpu, text, textColor, strokeColor, option, notAnimated, callbacks, visible)
    if not gpu then
        print("WARNING: No window/gpu provided, not creating textlabel")
        return
    end

    visible = visible == nil and true or visible

    local callbacksValid = callbacks and type(callbacks) == "table"

    local obj = {
        b = box,
        s = nil,
        click = callbacksValid and callbacks.onClick,
        scroll = callbacksValid and callbacks.onScroll,
        unfocus = callbacksValid and callbacks.onUnfocus,
        keyTyped = callbacksValid and callbacks.onKeyTyped,
        drag = callbacksValid and callbacks.onDrag,
        render = callbacksValid and callbacks.onRender,
        r = radius,
        c = color,
        t = text,
        tc = textColor,
        sc = strokeColor,
        o = option,
        visible = visible,
        animInProgress = false,
        notAnim = notAnimated,
        interactable = true
    }

    obj.redraw = function()
        if obj.visible then
            local w, h = gpu.getSize()
            if obj.b.position.x < 0 or obj.b.position.y < 0 or obj.b.position.x + obj.b.size.x > w or obj.b.position.y + obj.b.size.y > h then
                print("ERROR: Textlabel out of bounds")
                return
            end

            local clampedRadius = clamp(obj.r or 0, 0, 4)
            local maxRadiusInPixels = math.floor(math.min(obj.b.size.x, obj.b.size.y) / 1.75)
            local pixelRadius = math.floor(clampedRadius * 2 * maxRadiusInPixels)
            pixelRadius = math.min(pixelRadius, maxRadiusInPixels)

            if not obj.o and obj.c then
                if pixelRadius > 0 then
                    filledRoundedRect(gpu, obj.b.position.x, obj.b.position.y, obj.b.size.x, obj.b.size.y, pixelRadius, obj.c)
                else
                    gpu.filledRectangle(obj.b.position.x, obj.b.position.y, obj.b.size.x, obj.b.size.y, obj.c)
                end
            end

            if obj.t then
                local maxTextWidth = obj.b.size.x
                local maxTextHeight = obj.b.size.y
                local fontSize = t.fitFontSizeForText(gpu, obj.t, maxTextWidth, maxTextHeight)

                gpu.drawText(
                    (obj.b.position.x + (obj.b.size.x / 2)) - (gpu.getTextLength(obj.t, fontSize, 1) / 2),
                    obj.b.position.y + (obj.b.size.y / 2) - ((7 * (math.floor(fontSize))) / 2),
                    obj.t,
                    obj.tc,
                    obj.c,
                    fontSize,
                    1
                )
            end

            if obj.sc and ((not obj.o) or obj.o == 0) then
                if pixelRadius > 0 then
                    roundedRectStroke(gpu, obj.b.position.x - 1, obj.b.position.y - 1, obj.b.size.x + 2, obj.b.size.y + 2, pixelRadius, obj.sc)
                else
                    gpu.rectangle(obj.b.position.x - 1, obj.b.position.y - 1, obj.b.size.x + 2, obj.b.size.y + 2, obj.sc)
                end
            end

            if obj.render then
                obj.render(gpu)
            end
        end
    end

    obj.redraw()

    return obj
end

return t
