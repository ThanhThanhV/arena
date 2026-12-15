AudioUtils 					= {}
AudioUtils.isOpenMusic 		= true
AudioUtils.isOpenEffect 	= true
AudioUtils.isOpenSound 		= true
AudioUtils.preMusicName 	= ''
-- AppNowPlayMusicId 			= nil
AudioUtils.soundsid			= {}
-- AppNowMusicName 			= ''
--
-- 播放接口 ccexp.AudioEngine:play2d(filename,loop,volume,profile="")
-- 单个 停止接口 ccexp.AudioEngine:stop(int) 
-- 全部 停止接口 ccexp.AudioEngine:stopAll()
-- 加载接口 ccexp.AudioEngine:preload()
-- 设置音量 setVolume(int audioID, float volume) -- 必须有参数
-- 设置音量 getVolume(int audioID)--必须有参数
-- 暂停AudioEngine::pause(int audioID)
-- 恢复AudioEngine::resume(int audioID)	
--
--提供给sdk 调用
function AudioUtils.pauseAll()
	ccexp.AudioEngine:pauseAll()
end		

--提供给sdk 调用
function AudioUtils.resumeAll()
	if AudioUtils.isOpenMusic and AppNowPlayMusicId then
		-- ccexp.AudioEngine:resumeAll()
		ccexp.AudioEngine:resume(AppNowPlayMusicId)
	end
end

function AudioUtils.playMusic(name)
	AudioUtils.preMusicName = name
	if name ~= AppNowMusicName and AudioUtils.isOpenMusic then
		AppNowMusicName = name
		if device.platform == "ios" or device.platform == "windows" then
			return AudioUtils.playMusicByDecode(name..".mp3", true)
		end
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
			return AudioUtils.playMusicByDecode(name..".ogg", true)
		end
		return AudioUtils.playMusicByDecode(name..".ogg", true)
	end
end

function AudioUtils.playMusicByDecode(musicid,isloop)
	local path = "res/music/bgm/"..musicid
	local sound = GameUserDefault.getFloat("m_volume") 
	if sound == 0 then
		sound = 0.7
	end
	g_writeResoucePath(path)
	if not cc.FileUtils:getInstance():isFileExist(path) then
		g_checkResNeedReplay(path)
	end
	if cc.FileUtils:getInstance():isFileExist(path) then
		AudioUtils.stopMusic()
		if AudioUtils.soundsid[path] then
			AppNowPlayMusicId = AudioUtils.soundsid[path]
			ccexp.AudioEngine:resume(AudioUtils.soundsid[path])
		else
			AppNowPlayMusicId = ccexp.AudioEngine:play2d(path,isloop,sound)
			AudioUtils.soundsid[path] = AppNowPlayMusicId
		end
		return AppNowPlayMusicId
	end
end

function AudioUtils.isMusicInstace(intsid)
	for k,v in pairs(AudioUtils.soundsid) do
		if v == intsid then
			return true
		end
	end
end

function AudioUtils.init()
	ccexp.AudioEngine:setMaxAudioInstance(128)
end

function AudioUtils.stopMusic()
	if AudioUtils.isOpenMusic then
		if AppNowPlayMusicId then
			-- ccexp.AudioEngine:setLoop(AppNowPlayMusicId,false)
			-- ccexp.AudioEngine:setVolume(AppNowPlayMusicId,0)
			-- ccexp.AudioEngine:stop(AppNowPlayMusicId)
			ccexp.AudioEngine:pause(AppNowPlayMusicId)

			-- AppNowPlayMusicId = nil
		end
	end
end

function AudioUtils.playEffect(effectid,isloop,issound)
	if device.platform == "android" then
		return AudioUtils.playEffectByDecode('res/music/ui/'..effectid..'.ogg', isloop, issound)
	end
	return AudioUtils.playEffectByDecode('res/music/ui/'..effectid..'.mp3', isloop, issound)
end

function AudioUtils.stopEffect()
	if AudioUtils.isOpenEffect or AudioUtils.isOpenSound then
		for i,v in ipairs(ccexp.AudioEngine:getAudioIDMap()) do
			if not AudioUtils.isMusicInstace(v) then
				ccexp.AudioEngine:setVolume(v,0)
				-- ccexp.AudioEngine:stop(v)
			end
		end
	end
end

function AudioUtils.playEffectByDecode(path,isloop,issound)
	if not cc.FileUtils:getInstance():isFileExist(path) then
		g_checkResNeedReplay(path)
	end
	g_writeResoucePath(path)
	if (not issound and AudioUtils.isOpenEffect) or (issound and AudioUtils.isOpenSound) then
		if cc.FileUtils:getInstance():isFileExist(path) then
			local sound = GameUserDefault.getFloat("e_volume") 
			if sound == 0 then
				sound = 1
			end
			if isloop == nil then
				isloop = false
			end
			return ccexp.AudioEngine:play2d(path,isloop,sound)
		end
	end
end

function AudioUtils.playFightEffect(id,isloop,issound)
	if device.platform == "android" then
		return AudioUtils.playEffectByDecode("res/music/effect/"..id..".ogg", isloop, issound)
	end
	return AudioUtils.playEffectByDecode("res/music/effect/"..id..".mp3", isloop, issound)
end

function AudioUtils.stopFightEffect(handle)
	if handle then
		ccexp.AudioEngine:setVolume(handle,0)
		-- ccexp.AudioEngine:stop(handle)
	end
end

function AudioUtils.playGuideEffect(id)
	if device.platform == "android" then
		return AudioUtils.playEffectByDecode("res/music/guide/"..id..".ogg", false)
	end
	return AudioUtils.playEffectByDecode("res/music/guide/"..id..".mp3", false)
end

function AudioUtils.playButtonEffect()
	if AudioUtils.isOpenEffect then
		if g_is_ios_check then
			AudioUtils.playEffect("clicki")
		else
			AudioUtils.playEffect("click")
		end
	end
end

function AudioUtils.openMusic()
	AudioUtils.isOpenMusic = true
	GameUserDefault.setString("music","open")
	if AudioUtils.preMusicName ~= AppNowMusicName then
		AudioUtils.playMusic(AudioUtils.preMusicName)
	elseif AppNowPlayMusicId then
		ccexp.AudioEngine:resume(AppNowPlayMusicId)
	end
end

function AudioUtils.closeMusic()
	AudioUtils.isOpenMusic = false
	GameUserDefault.setString("music","close")
	if AppNowPlayMusicId then
		ccexp.AudioEngine:pause(AppNowPlayMusicId)
	end
end

function AudioUtils.openEffect()
	AudioUtils.isOpenEffect = true
	GameUserDefault.setString("effect","open")
end

function AudioUtils.closeEffect()
	AudioUtils.isOpenEffect = false
	GameUserDefault.setString("effect","close")
	for i,v in ipairs(ccexp.AudioEngine:getAudioIDMap()) do
		if not AudioUtils.isMusicInstace(v) then
			ccexp.AudioEngine:stop(v)
		end
	end
end

function AudioUtils.openSound()
	AudioUtils.isOpenSound = true
	GameUserDefault.setString("sound","open")
end

function AudioUtils.closeSound()
	AudioUtils.isOpenSound = false
	GameUserDefault.setString("sound","close")
	for i,v in ipairs(ccexp.AudioEngine:getAudioIDMap()) do
		if not AudioUtils.isMusicInstace(v) then
			ccexp.AudioEngine:stop(v)
		end
	end
end

function AudioUtils.setMusicVolume(volume)
	GameUserDefault.setFloat("m_volume",volume)
    if AppNowPlayMusicId then
    	ccexp.AudioEngine:setVolume(AppNowPlayMusicId, volume)
    end
end

function AudioUtils.getMusicVolume()
    return GameUserDefault.getFloat("m_volume")
end

function AudioUtils.setEffectVolume(volume)
	GameUserDefault.setFloat("e_volume",volume)
    for i,v in ipairs(ccexp.AudioEngine:getAudioIDMap()) do
		if not AudioUtils.isMusicInstace(v) then
			ccexp.AudioEngine:setVolume(v, volume)
		end
	end
end

function AudioUtils.getEffectVolume()
    return GameUserDefault.getFloat("e_volume")
end

return AudioUtils