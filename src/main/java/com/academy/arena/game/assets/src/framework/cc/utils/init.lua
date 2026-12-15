--- init utils package
-- @author zrong(zengrong.net)
-- Creation 2014-01-02
local utils = {}

utils.ByteArray = g_requireByDecode("src.framework.cc.utils.ByteArray")
utils.ByteArrayVarint = g_requireByDecode("src.framework.cc.utils.ByteArrayVarint")
utils.Gettext = g_requireByDecode("src.framework.cc.utils.Gettext")

return utils
