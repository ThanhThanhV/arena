GameUserDefault = {}

GameUserDefault.startCount = 0

local userDefault = cc.UserDefault:getInstance()

local fileUtils = cc.FileUtils:getInstance()

function GameUserDefault.init()
	GameUserDefault.startCount = tonumberEx(GameUserDefault.getString("startCount"))
	if GameUserDefault.startCount == 0 then
		GameUserDefault.setString("startCount","1")
		GameUserDefault.setString("music","open")
		GameUserDefault.setString("effect","open")
		GameUserDefault.setString("sound","open")
		GameUserDefault.startCount = 1
		if g_is_low_ios then
			GameUserDefault.setString("highPic","close")
		else
			GameUserDefault.setString("highPic","open")
		end
		GameUserDefault.isHighPic = GameUserDefault.getString("highPic") == "open"
		g_sdk_uploadDatas("install")
		if GameUserDefault.isHighPic then
			cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_AUTO)
		else
			cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444)
		end
	else
		GameUserDefault.startCount = tonumberEx(GameUserDefault.startCount) + 1
		GameUserDefault.setString("startCount","" .. GameUserDefault.startCount)
		AudioUtils.isOpenMusic = GameUserDefault.getString("music") == "open"
		AudioUtils.isOpenEffect = GameUserDefault.getString("effect") == "open"
		AudioUtils.isOpenSound = GameUserDefault.getString("sound") == "open"
		GameUserDefault.isHighPic = GameUserDefault.getString("highPic") == "open"
		if GameUserDefault.isHighPic then
			cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_AUTO)
		else
			cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444)
		end
	end

	
	if GameUserDefault.getString("game_language") ~= "" then
		g_language = GameUserDefault.getString("game_language")
	end

	-- local day = 
	print("begin init userDefault data:")
	GameUserDefault.initData()
	print("end init userDefault data:")
end


function GameUserDefault.setMusicSetting()
	print("AudioUtils.isOpenMusic-",AudioUtils.isOpenMusic)
	if AudioUtils.isOpenMusic then
		AudioUtils.closeMusic()
	else
		AudioUtils.openMusic()
	end
end

function GameUserDefault.setEffectSetting()
	if AudioUtils.isOpenEffect then
		AudioUtils.closeEffect()
	else
		AudioUtils.openEffect()
	end
end

function GameUserDefault.setEffectSetting()
	if AudioUtils.isOpenEffect then
		AudioUtils.closeEffect()
	else
		AudioUtils.openEffect()
	end
end

function GameUserDefault.setSoundSetting( ... )
	if AudioUtils.isOpenSound then
		AudioUtils.closeSound()
	else
		AudioUtils.openSound()
	end
end

function GameUserDefault.setHurtNumSetting( ... )
	if GameUserDefault.isOpenHurtNum then
		GameUserDefault.setString("hurtNum","close")
		GameUserDefault.isOpenHurtNum = false
	else
		GameUserDefault.setString("hurtNum","open")
		GameUserDefault.isOpenHurtNum = true
	end
end


function GameUserDefault.getString(stringKey)
	GameUserDefault.pushData = GameUserDefault.pushData or {}
	if GameUserDefault.pushData[stringKey] == nil or GameUserDefault.pushData[stringKey] == "" then
		GameUserDefault.pushData[stringKey] = userDefault:getStringForKey(stringKey)	
	end
	return GameUserDefault.pushData[stringKey]

end

function GameUserDefault.setString(stringKey,value)
	GameUserDefault.pushData = GameUserDefault.pushData or {}
	GameUserDefault.pushData[stringKey] = value
	return userDefault:setStringForKey(stringKey,value)
end

function GameUserDefault.getInteger(stringKey)
	return userDefault:getIntegerForKey(stringKey)
end

function GameUserDefault.setInteger(stringKey,value)
	return userDefault:setIntegerForKey(stringKey,value)
end

function GameUserDefault.setFloat(stringKey,value)
	return userDefault:setFloatForKey(stringKey,value)
end


function GameUserDefault.getFloat(stringKey)
	return userDefault:getFloatForKey(stringKey)
end

function GameUserDefault.saveLocalData(name,data)
	local path = string.format("%s/"..name,cc.FileUtils:getInstance():getWritablePath())
	local file = io.open(path,"wb")
	local tab_to_str = tableToStr(data)
    file:write(tab_to_str)
    file:close()
end

function GameUserDefault.deleteLocalData(name)
	local path = string.format("%s/"..name,cc.FileUtils:getInstance():getWritablePath())
    os.remove(path)
end

function GameUserDefault.getWriteData(name)
	local temp = {}
	g_player.id = g_player.id or 0
	local path = string.format("%s/"..name,cc.FileUtils:getInstance():getWritablePath())
    if fileUtils:isFileExist(path) then
	   	local readStr = fileUtils:getStringFromFile(path)
	   	if readStr ~= nil and readStr ~= "" then
		    temp = strToTable(readStr)
	   	end
    end
    -- dump(UAD,"获取")
    return temp
end

function GameUserDefault.getLocalData(name)
	local temp = {}
	local path = string.format("%s"..name,cc.FileUtils:getInstance():getWritablePath())
	print(path,"88888")
    if fileUtils:isFileExist(path) then
	   	local readStr = fileUtils:getStringFromFile(path)
	   	if readStr ~= nil and readStr ~= "" then
		    temp = strToTable(readStr)
	   	end
    end
    -- dump(UAD,"获取")
    return temp
end
-- 存取当天数据 value 必须是json数据格式
function GameUserDefault.setDayCache(key,value)
	if not key or not value then
		return
	end
	local time = os.time()
	local date = os.date("%Y/%m/%d", time)
	local data = GameUserDefault.getDayCache(key)
	if data then
		-- data.value = data.value or {}
		table.insert(data.value,value)
	else
		data = data or  {}
		data['date'] = date;
		data["value"] = data["value"] or {}
		table.insert( data["value"],value )
	end
	
	cc.UserDefault:getInstance():setStringForKey(key,json.encode(data))
end

function GameUserDefault.getDayCache(key)
	if not key then
		return
	end
	local time = os.time()
	local date = os.date("%Y/%m/%d", time)
	local d = cc.UserDefault:getInstance():getStringForKey(key)
	if d and d ~= "" then
		d = json.decode(d)
		if d.date == date then
			return d
		else
			return nil
		end
	else
		return nil
	end
end


function GameUserDefault.getSignCache(key)
	if not key then
		return
	end
	local time = os.time()
	local date = os.date("%Y/%m/%d", time)
	local d = cc.UserDefault:getInstance():getStringForKey(key)
	if d and d ~= "" then
		d = json.decode(d)
		-- if d.date == date then
			return d
		-- else
		-- 	return nil
		-- end
	else
		return nil
	end
end

function GameUserDefault.is_include(value, tbl)
    for i,v in ipairs (tbl) do
        if v == value then
            return true
        end
    end
    return false
end
function GameUserDefault.initData()
	-- GameUserDefault.getUserData()
	-- GameUserDefault.getNPCData()
end


return GameUserDefault
