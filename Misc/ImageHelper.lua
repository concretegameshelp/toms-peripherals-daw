local t = {}

function t.getPixelColor(image, x, y)
  -- clamp x and y inside image bounds
  local width, height = image:getWidth(), image:getHeight()
  x = math.max(1, math.min(width, x))
  y = math.max(1, math.min(height, y))
  return image.getRGB(image, x - 1, y - 1)
end

-- reads a binary file fully and returns a table of bytes (numbers 0-255)
function t.readFileBytes(filename)
  local file = io.open(filename, "rb")
  if not file then
    error("Failed to open image file: " .. filename)
  end

  local bytes = {}
  local byte = file:read(1)
  while byte do
    bytes[#bytes + 1] = string.byte(byte)
    byte = file:read(1)
  end

  file:close()
  return bytes
end

function t.cropImage(image, x, y, width, height, gpu)
    local cropped = gpu.newImage(width, height)
    local origWidth, origHeight = image:getWidth(), image:getHeight()

    -- clamp crop rectangle to image bounds
    x = math.max(1, math.min(origWidth, x))
    y = math.max(1, math.min(origHeight, y))
    width = math.min(width, origWidth - x + 1)
    height = math.min(height, origHeight - y + 1)

    for cy = 1, height do
        for cx = 1, width do
            local color = image:getRGB(x + cx - 2, y + cy - 2) -- zero-based indexing
            cropped:setRGB(cx - 1, cy - 1, color)
        end
    end

    return cropped
end

function t.drawScaledImage(image, posX, posY, scale, gpu)
    local width, height = image:getWidth(), image:getHeight()
    for y = 0, height - 1 do
        for x = 0, width - 1 do
            local pixel = image:getRGB(x, y)
            local alpha = math.floor(pixel / 0x1000000)
            if alpha ~= 0 then
              gpu.filledRectangle(posX + x * scale,
                                  posY + y * scale,
                                  scale,
                                  scale,
                                  pixel)
            end
        end
    end
    gpu.sync()
end

return t
