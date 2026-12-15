-- tools/strip.lua: debug blocks out, everything else as it was.
local strip = dofile("tools/strip.lua")

assert(strip("a\n--@debug@\nb\n--@end-debug@\nc") == "a\nc")
assert(strip("a\n    --@debug@\n    b()\n    --@end-debug@\nc\n") == "a\nc\n", "indented marks")
assert(strip("-- @debug@ is how a block starts\nx") == "-- @debug@ is how a block starts\nx", "a mark in prose")
