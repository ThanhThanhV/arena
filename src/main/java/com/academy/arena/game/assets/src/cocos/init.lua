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
-- require("LuaPanda").start("127.0.0.1",8818)

g_requireByDecode "cocos.cocos2d.Cocos2d"
g_requireByDecode "cocos.cocos2d.Cocos2dConstants"
g_requireByDecode "cocos.cocos2d.functions"

__G__TRACKBACK__ = function(msg)
    local msg = debug.traceback(msg, 3)
    print(msg)
    return msg
end

-- opengl
g_requireByDecode "cocos.cocos2d.Opengl"
g_requireByDecode "cocos.cocos2d.OpenglConstants"
-- audio
g_requireByDecode "cocos.cocosdenshion.AudioEngine"
-- cocosstudio
if nil ~= ccs then
    g_requireByDecode "cocos.cocostudio.CocoStudio"
end
-- ui
if nil ~= ccui then
    g_requireByDecode "cocos.ui.GuiConstants"
    g_requireByDecode "cocos.ui.experimentalUIConstants"
end

-- extensions
g_requireByDecode "cocos.extension.ExtensionConstants"
-- network
g_requireByDecode "cocos.network.NetworkConstants"
-- Spine
if nil ~= sp then
    g_requireByDecode "cocos.spine.SpineConstants"
end

g_requireByDecode "cocos.cocos2d.deprecated"
g_requireByDecode "cocos.cocos2d.DrawPrimitives"

-- Lua extensions
g_requireByDecode "cocos.cocos2d.bitExtend"

-- CCLuaEngine
g_requireByDecode "cocos.cocos2d.DeprecatedCocos2dClass"
g_requireByDecode "cocos.cocos2d.DeprecatedCocos2dEnum"
g_requireByDecode "cocos.cocos2d.DeprecatedCocos2dFunc"
g_requireByDecode "cocos.cocos2d.DeprecatedOpenglEnum"

-- register_cocostudio_module
if nil ~= ccs then
    g_requireByDecode "cocos.cocostudio.DeprecatedCocoStudioClass"
    g_requireByDecode "cocos.cocostudio.DeprecatedCocoStudioFunc"
end


-- register_cocosbuilder_module
g_requireByDecode "cocos.cocosbuilder.DeprecatedCocosBuilderClass"

-- register_cocosdenshion_module
g_requireByDecode "cocos.cocosdenshion.DeprecatedCocosDenshionClass"
g_requireByDecode "cocos.cocosdenshion.DeprecatedCocosDenshionFunc"

-- register_extension_module
g_requireByDecode "cocos.extension.DeprecatedExtensionClass"
g_requireByDecode "cocos.extension.DeprecatedExtensionEnum"
g_requireByDecode "cocos.extension.DeprecatedExtensionFunc"

-- register_network_module
g_requireByDecode "cocos.network.DeprecatedNetworkClass"
g_requireByDecode "cocos.network.DeprecatedNetworkEnum"
g_requireByDecode "cocos.network.DeprecatedNetworkFunc"

-- register_ui_module
if nil ~= ccui then
    g_requireByDecode "cocos.ui.DeprecatedUIEnum"
    g_requireByDecode "cocos.ui.DeprecatedUIFunc"
end

-- cocosbuilder
g_requireByDecode "cocos.cocosbuilder.CCBReaderLoad"

-- physics3d
-- g_requireByDecode "cocos.physics3d.physics3d-constants"

if CC_USE_FRAMEWORK then
    g_requireByDecode "cocos.framework.init"
end
