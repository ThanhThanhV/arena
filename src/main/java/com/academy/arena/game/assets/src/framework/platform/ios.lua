
if cc.bPlugin_ then
	luaoc = g_requireByDecode("cocos.cocos2d.luaoc")
else
	luaoc = g_requireByDecode(cc.PACKAGE_NAME .. ".luaoc")
end

function device.showAlertIOS(title, message, buttonLabels, listener)
end
