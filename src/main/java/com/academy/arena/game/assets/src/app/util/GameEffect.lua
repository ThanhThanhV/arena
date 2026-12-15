local GameEffect = class("GameEffect",cc.Node)

local manager = ccs.ArmatureDataManager:getInstance()
GameEffect.allEffect = GameEffect.allEffect or {}
GameEffect.realeaseEffectCount = GameEffect.realeaseEffectCount or {}
function GameEffect.createEffect(uiParent,_type,effectId,eventfunc,endFunc,isRemove,isLoop)
    isLoop = isLoop or 0
    isRemove = isRemove
    if isRemove == nil then
        isRemove = true
    end
    if type(uiParent) == "number" then -- 防止错位
    	local gameEffect = GameEffect:create(nil,uiParent,_type,effectId,eventfunc,endFunc,isRemove)	
		return gameEffect
    end
	local gameEffect = GameEffect:create(uiParent,_type,effectId,eventfunc,endFunc,isRemove,isLoop)	
	return gameEffect
end

function GameEffect:ctor(uiParent,_type,effectId,eventfunc,endFunc,isRemove,isLoop)	
	self:enableNodeEvents()
	effectId = effectId or 0
	self.effectId = effectId 
	self.positionXn = 0
	self.positionYn = 0
	local path = ""
	local fileTitle = ""
	if _type == 0 then
		fileTitle = 'sbody'
	elseif _type == 1 then -- "effect/effect_".. effectId ..".csb" 
		fileTitle = "seffect"
	elseif _type == 2 then -- "buff/buff_".. effectId ..".csb"
		fileTitle = "sbuff"
	elseif _type == 3 then
		fileTitle = "sanim"	
	elseif _type == 4 then
		fileTitle = "uieffect"
	elseif _type == 5 then
		fileTitle = "sstay"
	end
	if GAME_NAME == "xiyou" then
		if _type == 0 then
			_type = 3
			fileTitle = "sanim"
		end
	end
	path = "res/"..fileTitle.."/"..fileTitle .."_".. effectId ..".csb" 
	local plistPath = "res/"..fileTitle.."/"..fileTitle .."_".. effectId ..".plist" 
	local pngPath = "res/"..fileTitle.."/"..fileTitle .."_".. effectId ..".png" 
	local pvrPath = "res/"..fileTitle.."/"..fileTitle .."_".. effectId ..".pvr.ccz" 
	self.animationType = 0  --1 序列帧 2 spine
	-- if g_isFileExist(path) then
 --        if not  g_isFileExist(path) then
 --            -- assert(false,"动画资源没有"..effectId)
 --        else
 --        	if g_loadingPngOrPvrCsb(path) then
	--         elseif g_isFileExist(pngPath) then
	--             g_addArmatureFileInfos(pngPath,plistPath,path)
	--         elseif g_isFileExist(pvrPath) then
	--             g_addArmatureFileInfos(pvrPath,plistPath,path)
	--         else
	--             -- assert(false,"动画资源异常，检查 png pvr csb 名字是否对应"..path)
	--         end
 --        end
	-- 	self.animationType = 1
	-- else
 --        -- assert(false,"动画资源没有"..path)
		self.animationType = 2
	-- end

	if self.animationType == 1 then
		self.effect = ccs.Armature:create(fileTitle.."_"..effectId)
	    self.effect:getAnimation():playWithIndex(0, -1, isLoop)
	    self.effect:setPosition(cc.p(0,0))
	    if eventfunc then
	        self.effect:getAnimation():setFrameEventCallFunc(eventfunc)
	    end
	    self.effect:getAnimation():setMovementEventCallFunc(function (frame,event)
	        if event == 0 then
	            -- print("play___start",event)
	        elseif event == 1 then
	            if isRemove then
	                self.effect:removeFromParent()
	                g_removeArmatureFileInfo(path)
	            end
	            if endFunc then
	                endFunc()
	            end
	        end
	    end)
	    self.effect:setAnchorPoint(cc.p(0.5,0.5))
	elseif self.animationType == 2 then
		path = fileTitle.."/"..fileTitle .."_".. effectId
		if GAME_NAME == "xiyou" then
			g_isFileExist(path..".skel")
			g_isFileExist(path..".atlas")
			g_isFileExist(path..".png")
		else
			if g_is_ios_check and fileTitle == 'sbody' and not NODECODE and not g_isFileExist("res/"..path..".json")  then
				effectId = 100000
				path = fileTitle.."/"..fileTitle .."_".. effectId
			end
			if string.find(FAXINGNAME,"moya") then
				g_getdecode("res/"..path..".atlas")
				g_getdecode("res/"..path..".json")
				g_getdecode("res/"..path..".png")
			else
				g_getdecode(path..".atlas")
				g_getdecode(path..".json")
				g_getdecode(path..".png")
			end
		end


	    if NEED_RECORD_RESOURCE then
	        g_writeResoucePath("res/"..path..".atlas")
	        g_writeResoucePath("res/"..path..".png")
	        g_writeResoucePath("res/"..path..".json")
	    end
		
	    if GAME_NAME == "xiyou" then
			if not g_isFileExist(path..".skel") and _type ~= 3 then
				self.effect = cc.Node:create()
				self.effect.isNoRes = true
				self:addChild(self.effect)
				return
			end
			if not cc.FileUtils:getInstance():isFileExist(path..".skel") and _type == 3 then
				effectId = 235091
				path = fileTitle.."/"..fileTitle .."_".. effectId
			end
			print('创建动画', 'fileTitle:'..fileTitle, 'effectId:'..effectId)
			self.effect = sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. effectId,path..".skel",path..".atlas",1)

			local _Cloudtype = g_tab("TAB_ModelInfo",effectId,"Cloud")
			if _Cloudtype and _type == 3 and _Cloudtype ~= 0 then
				local effect = GameEffect.createEffect(uiParent,4,999,nil,nil,false,true)
				effect:setAnimation(0,"animation".._Cloudtype,true)
				effect:addTo(self.effect,-1)
			end
		else
			-- if device.platform ~= "ios" and not cc.FileUtils:getInstance():isFileExist(g_getdecode("res/"..path..".json")) then
			-- 	self.effect = cc.Node:create()
			-- 	self.effect.isNoRes = true
			-- 	self:addChild(self.effect)
			-- 	if uiParent then
			-- 		uiParent.haveNoAllRes = true
			-- 		print("添加关闭")
			-- 		g_scheduleNodeAction(g_manager,function ( ... )
			-- 			local uType = uiParent.uType
			-- 			g_opendownload_small_packUI(uiParent.__cname,uType)
			-- 		end)
			-- 	end
			-- 	return
			-- end
			-- self.effect = sp.SkeletonAnimation:create(path..".json",path..".atlas")
			print('创建动画', 'fileTitle:'..fileTitle, 'effectId:'..effectId)
			if not sp.SkeletonAnimation:isExistSkeletonDataInCache(fileTitle .."_".. effectId) then
				if string.find(FAXINGNAME,"moya") then
						sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. effectId,g_getdecode("res/"..path..".json"),g_getdecode("res/"..path..".atlas"),1)
				else
					sp.SkeletonAnimation:readSkeletonDataToCache(fileTitle .."_".. effectId,g_getdecode(path..".json"),g_getdecode(path..".atlas"),1)
				end
			end
			-- print(self.__cname, debug.getinfo(1).currentline, '创建精灵！！', 'fileTitle:'..fileTitle, 'effectId:'..effectId)
			-- if not g_isFileExist(g_getdecode(path..".atlas")) then
				-- g_print(self.__cname, debug.getinfo(1).currentline, '创建失败！！', 'fileTitle:'..fileTitle, 'effectId:'..effectId)
			-- end
			self.effect = sp.SkeletonAnimation:createFromCache(fileTitle .."_".. effectId)
	    end

	    self.animationKey = fileTitle .."_".. effectId
		
-- 		print(sp.SkeletonAnimation:readSkeletonDataToCache("sanim_1101","res/sanim/sanim_1101.json","res/sanim/sanim_1101.atlas",1))

-- print(sp.SkeletonAnimation:getSkeletonDataFromCache("sanim_1101"))

-- print(sp.SkeletonAnimation:isExistSkeletonDataInCache("sanim_1101"))

		self.effect:setOpacityModifyRGB(true)
		self.effect:setPosition(cc.p(0,0))
		self.effect:setAnchorPoint(cc.p(0.5,0.5))

		-- sp.EventType.ANIMATION_START     0
		-- sp.EventType.ANIMATION_END       2
		-- sp.EventType.ANIMATION_COMPLETE  3
		-- sp.EventType.ANIMATION_EVENT     5
		
	    self.effect:registerSpineEventHandler(function(frame)
	    	if eventfunc then
	    		eventfunc(frame.eventData.name)
	    	end
	    end, 5)

	    self.effect:registerSpineEventHandler(function(frame)
	    	if endFunc then
	        	endFunc(frame)
	        end
	        if isRemove then
	        	local ca = cc.CallFunc:create(function ( ... )
	        		if self:getParent() then
	        			self:getParent():removeChild(self)
	        		end
	        	end)
	        	self:runAction(cc.Sequence:create(cc.DelayTime:create(0.01),ca))
	        	--print('Spine endFunc remove:',  path..".png")
	        end
	    end, 3)
	end

	-- print("-----------fileTitle..effectId",self.animationType)
	if self.effect == nil then
		assert(false,"找不到动画")
	end

	GameEffect.allEffect[self.animationKey] = GameEffect.allEffect[self.animationKey] or 0
	GameEffect.allEffect[self.animationKey] = GameEffect.allEffect[self.animationKey] + 1
	self:addChild(self.effect)
end

function GameEffect:addAnimation(index,name,isLoop)
	if self.effect.isNoRes then
		return
	end
	self.effect:addAnimation(index,name,isLoop)
end

function GameEffect:setAnimation(index,name,isLoop)
	if self.effect.isNoRes then
		return
	end
	self.effect:setAnimation(index,name,isLoop)
end

function GameEffect:getAnimation()
	if self.effect.isNoRes then
		return
	end
	return self.effect:getAnimation()
end

function GameEffect:setAnchorPoint(args)
	if self.effect.isNoRes then
		return
	end
	self.effect:setAnchorPoint(args)
end

function GameEffect:setScaleY(y)
	if self.effect.isNoRes then
		return
	end
	return self.effect:setScaleY(y)
end

function GameEffect:setScale(scale)
	if self.effect.isNoRes then
		return
	end
	return self.effect:setScale(scale)
end

function GameEffect:setScaleX(x)
	if self.effect.isNoRes then
		return
	end
	return self.effect:setScaleX(x)
end

function GameEffect:getContentSize()
	if self.effect.isNoRes then
		return cc.size(0,0)
	end
	self.effect:update(0)
	return self.effect:boundingBox()
end

function GameEffect:getPosition()
	if self.effect.isNoRes then
		return cc.p(0,0)
	end
	self.effect:getPosition()
end

function GameEffect:removeFromParent(temp)
	self.effect:removeFromParent(temp)
end

function GameEffect:runAction(temp)
	if self.effect.isNoRes then
		return
	end
	self.effect:runAction(temp)
end

function GameEffect:stopAllActions()
	self.effect:stopAllActions()
end

function GameEffect:setRotation(angle)
	if self.effect.isNoRes then
		return
	end
	self.effect:setRotation(angle)
end

function GameEffect:setOpacity(opacity)
	if self.effect.isNoRes then
		return
	end
	self.effect:setOpacity(opacity)
end

function GameEffect:setMix(name1,name2,times)
	if self.effect.isNoRes then
		return
	end
	self.effect:setMix(name1,name2,times)
end

function GameEffect:addTo(parent,zorder)
	zorder = zorder or 0
	self:setTag(11133)
	parent:addChild(self,zorder)
end

function GameEffect:setPosition( ... )
	if self.effect.isNoRes then
		return
	end
	local args = {...}
	if #args == 2 then
		self.effect:setPosition(cc.p(args[1],args[2]))
		self.positionXn = args[1]
		self.positionYn = args[2]
	elseif #args == 1 and type(args[1]) == "table" then
		self.effect:setPosition(args[1])
		self.positionXn = args[1].x
		self.positionYn = args[1].y
	end
end

function GameEffect:setTimeScale(scale)
	if self.effect.isNoRes then
		return
	end
	self.effect:setTimeScale(scale)
end

function GameEffect:setSkin(skinName)
	if self.effect.isNoRes then
		return
	end
	self.effect:setSkin(skinName)
end

function GameEffect:getPositionX()
	return self.positionXn
end

function GameEffect:getPositionY()
	return self.positionYn
end

function GameEffect:setZOrder(order)
	if self.effect.isNoRes then
		return
	end
	self.effect:setZOrder(order)
end

function GameEffect:destroy()
	
end

function GameEffect:onEnter()
	print("--GameEffect- onEnter",self.animationKey,GameEffect.allEffect[self.animationKey])
end

function GameEffect:onExit()
	-- print("->>>>onExit",self.animationKey)
	if not self.animationKey then
		return
	end
	if self.animationType == 1 then
		return
	end
	if self.effect then
		-- print("removeChild",self.effect)
		self:removeChild(self.effect)
	end
	if self.animationKey == "uieffect_23" then
		return
	end
	-- print("--GameEffect- onCleanupCallback_",self.animationKey,GameEffect.allEffect[self.animationKey])
	GameEffect.allEffect[self.animationKey] = GameEffect.allEffect[self.animationKey] - 1
	-- GameEffect.realeaseEffectCount[self.animationKey] = GameEffect.realeaseEffectCount[self.animationKey] or 0
	if GameEffect.allEffect[self.animationKey] == 0 then
		-- if GameEffect.realeaseEffectCount[self.animationKey] < 5 then
		-- 	GameEffect.realeaseEffectCount[self.animationKey] = GameEffect.realeaseEffectCount[self.animationKey] + 1
		-- 	print("--GameEffect- [no ]removeSkeletonData",self.animationKey)
		-- else
			-- GameEffect.realeaseEffectCount[self.animationKey] = 0


			-- dump(dd)

			if device.platform == "ios" then
				local str = cc.Director:getInstance():getTextureCache():getCachedTextureInfo()
				local dd = string.split(str,"textures,")
				dd = string.split(dd[2],"KB")
				dd = string.split(dd[2],"MB")
				dd = string.split(dd[1],"(")
				local mem = tonumber(dd[2])
				print("纹理占用内存",mem)

				if g_is_low_ios then
					if mem <= 500 then
						if g_is_ios_check then
							return
						end
						-- sp.SkeletonAnimation:removeSkeletonData(self.animationKey)
						-- cc.Director:getInstance():getTextureCache():removeUnusedTextures()
						return
					end
				else
					if mem <= 800 then
						if g_is_ios_check then
							return
						end
						-- sp.SkeletonAnimation:removeSkeletonData(self.animationKey)
						-- cc.Director:getInstance():getTextureCache():removeUnusedTextures()
						return
					end
				end


			elseif device.platform == "android" or device.platform == "windows" then
				local str = cc.Director:getInstance():getTextureCache():getCachedTextureInfo()
				local dd = string.split(str,"textures,")
				dd = string.split(dd[2],"KB")
				dd = string.split(dd[2],"MB")
				dd = string.split(dd[1],"(")
				local mem = tonumber(dd[2])
				local limitmem = 2000
				if g_is_low_ios then
					limitmem = 1200
				end
				if g_total_rem then
					limitmem = g_total_rem * 0.3 - 300
				end
				if mem <= limitmem then
					return
				end
			end
			for k,v in pairs(GameEffect.allEffect) do
				if v == 0 then
					sp.SkeletonAnimation:removeSkeletonData(k)
				end
			end
			-- sp.SkeletonAnimation:removeSkeletonData(self.animationKey)
			-- print("--GameEffect- [yes]removeSkeletonData",self.animationKey)
			cc.Director:getInstance():getTextureCache():removeUnusedTextures()
		-- end
	elseif GameEffect.allEffect[self.animationKey] < 0 then
		assert(false,"动画释放错误")
	end

end
function GameEffect:onExitCallback_()
	-- print("->>>>onExitCallback_",self.animationKey)
end


function GameEffect:onCleanup( ... )
	-- print("--GameEffect- onCleanup",self.animationKey)
end

function GameEffect:onCleanupCallback_()
	
	
end

return GameEffect