local colors =  {
    bg = 0x2b2b2b,
    fgg = 0x333333,
    fg = 0xdac96f,
    tc = 0xe8e7e3,
    sc = 0xa19347,
    gc = 0x5DA271,
    darkerGc = 0x437551,
    rc = 0xC95B4F,
    darkerRc = 0x9C463D,
    bc = 0x6FA2BD,
    darkerBc = 0x547A8C,
    lc = 0x404040,
    lcc = 0x7A7A7A,
    dark28 = 0x141414,
    dark20 = 0x1C1C1C,
    pianoWhite = 0x333333,
    pianoBlack = 0x242424,
    barDividers = 0x5C5C5C,
    transparent = 0x00000000,
}

function colors.darkenColor(hex, amount)
    local num = type(hex) == "string" and tonumber(hex, 16) or hex
    
    local r = math.floor(num / 65536) % 256
    local g = math.floor(num / 256) % 256
    local b = num % 256
    
    local new_r = math.max(0, r - amount)
    local new_g = math.max(0, g - amount)
    local new_b = math.max(0, b - amount)
    
    local new_num = (new_r * 65536) + (new_g * 256) + new_b
    
    return new_num
end

return colors
