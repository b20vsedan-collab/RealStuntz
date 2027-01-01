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

T.test("the picked width is told in any vehicle in first person, and taken back after it", function()
    local FP, FOV = "CAMERA::_IS_IN_FULL_FIRST_PERSON_MODE", "realstuntz.fov"
    local function last() local e = T.events(FOV) return #e > 0 and e[#e].payload or nil end
    T.reset() T.clear_events()
    T.fake("PLAYER::GET_PLAYER_PED", "h", 1)
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 7)
    T.fake("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h", 1)
    T.fake("ENTITY::GET_ENTITY_MODEL", "u64", 1234)
    T.fake("VEHICLE::IS_THIS_MODEL_A_BIKE", "b", true)
    T.fake(FP, "b", true)
    T.wait(600)
    T.equal(last(), nil) -- nothing picked, nothing said
    T.equal(vise.exports.call("realstuntz.set_fov", 500), false)
    T.equal(vise.exports.call("realstuntz.set_fov", 110), true)
    T.wait(300)
    T.equal(last(), 110)
    local n = #T.events(FOV)
    T.wait(2000) -- said again, twice a second, so that the plugin knows we are still there
    T.truthy(#T.events(FOV) >= n + 3 and #T.events(FOV) <= n + 5, tostring(#T.events(FOV) - n))
    T.fake(FP, "b", false)
    T.wait(300)
    T.equal(last(), 0)
    T.fake(FP, "b", true) T.wait(300) T.equal(last(), 110)
    T.fake("CAMERA::IS_CINEMATIC_CAM_RENDERING", "b", true) T.wait(300) T.equal(last(), 0)
    T.fake("CAMERA::IS_CINEMATIC_CAM_RENDERING", "b", false) T.wait(300) T.equal(last(), 110)
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 9) T.fake("VEHICLE::IS_THIS_MODEL_A_BIKE", "b", false) -- a car
    T.wait(1500) T.equal(last(), 110)
    T.clear_events() T.wait(1500) T.equal(last(), 110)
    T.fake("PED::GET_VEHICLE_PED_IS_USING", "h", 0) T.wait(600) T.equal(last(), 0) -- on foot
    T.truthy(T.log_count("realstuntz_fov.asi does not answer") > 0) -- no plugin in this test: it says so
    vise.exports.call("realstuntz.set_fov", 0)
end)
