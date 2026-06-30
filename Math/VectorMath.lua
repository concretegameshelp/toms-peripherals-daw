local t = {}

function t.getVectorMagnitude(x, y, z)
 local s = 0
 s=s+x*x
 s=s+y*y
 s=s+z*z
 return math.sqrt(s)
end

return t