--[[

Copyright (c) 2014-2017 Chukong Technologies Inc.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.

]]

if type(DEBUG) ~= "number" then DEBUG = 0 end

-- load framework
printInfo("")
printInfo("# DEBUG                        = " .. DEBUG)
printInfo("#")

device     = g_requireByDecode("cocos.framework.device")
display    = g_requireByDecode("cocos.framework.display")
audio      = g_requireByDecode("cocos.framework.audio")
transition = g_requireByDecode("cocos.framework.transition")

g_requireByDecode("cocos.framework.extends.NodeEx")
g_requireByDecode("cocos.framework.extends.SpriteEx")
g_requireByDecode("cocos.framework.extends.LayerEx")
g_requireByDecode("cocos.framework.extends.MenuEx")

if ccui then
g_requireByDecode("cocos.framework.extends.UIWidget")
g_requireByDecode("cocos.framework.extends.UICheckBox")
g_requireByDecode("cocos.framework.extends.UIEditBox")
g_requireByDecode("cocos.framework.extends.UIListView")
g_requireByDecode("cocos.framework.extends.UIPageView")
g_requireByDecode("cocos.framework.extends.UIScrollView")
g_requireByDecode("cocos.framework.extends.UISlider")
g_requireByDecode("cocos.framework.extends.UITextField")
end

g_requireByDecode("cocos.framework.package_support")

-- register the build-in packages
cc.register("event", g_requireByDecode("cocos.framework.components.event"))

-- export global variable
local __g = _G
cc.exports = {}
setmetatable(cc.exports, {
    __newindex = function(_, name, value)
        rawset(__g, name, value)
    end,

    __index = function(_, name)
        return rawget(__g, name)
    end
})

-- disable create unexpected global variable
function cc.disable_global()
    setmetatable(__g, {
        __newindex = function(_, name, value)
            error(string.format("USE \" cc.exports.%s = value \" INSTEAD OF SET GLOBAL VARIABLE", name), 0)
        end
    })
end

if CC_DISABLE_GLOBAL then
    cc.disable_global()
end
