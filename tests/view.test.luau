-- First person by our own key.
local T = require("vise_test")
T.test("F4 asks the game for its own first person, and back", function()
    local N = "CAMERA::_SET_VIEW_MODE_FIRST_PERSON"
    T.press("F4") T.wait(100)
    local c = T.calls(N, "b")
    T.equal(#c, 1) T.equal(c[1][1], true)
    T.fake("CAMERA::_IS_IN_FULL_FIRST_PERSON_MODE", "b", true)
    T.press("F4") T.wait(100)
    c = T.calls(N, "b")
    T.equal(#c, 2) T.equal(c[2][1], false)
end)
