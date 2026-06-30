local t = {}

function t.create(p, s)
    return {
        position = p,
        size = s,
        pointInBox = function(point)
            return (point.x >= p.x and point.x <= p.x+s.x and
                point.y >= p.y and point.y <= p.y+s.y)
        end,
        expand = function(sc)
            return {position = {x = p.x-sc, y = p.y-sc}, size = {x = s.x+(sc*2), y = s.y+(sc*2)}}
        end
    }
end


return t
