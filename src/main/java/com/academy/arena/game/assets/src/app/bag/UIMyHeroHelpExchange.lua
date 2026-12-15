local UIMyHeroHelpExchange = class("UIMyHeroHelpExchange",UIBase)

function UIMyHeroHelpExchange:onInit(  )
	self.csbPath = "res/ccs/UIMyHeroHelpExchange.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	local Panel_help_effect_1 = g_seekWidgetByName(self._root,"Panel_help_effect_1")
	local Panel_help_effect_2 = g_seekWidgetByName(self._root,"Panel_help_effect_2")

	local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level)
	local consume = {
		g_seekWidgetByName(self._root,"Panel_item_1"),g_seekWidgetByName(self._root,"Panel_item_2")
	}
	dump(data)
	for i,v in ipairs(data.u_Consume) do
		local item = consume[i]
		local Image_diamond = g_seekWidgetByName(item,"Image_diamond")
		local Text_deposit = g_seekWidgetByName(item,"Text_deposit")
		local Button_increase = g_seekWidgetByName(item,"Button_increase",handler(self,self.showHelpItemGetAwary))
		Button_increase.configid = v[1]
		g_showItemTips(Image_diamond,{configid = v[1]})
		g_loadTextureByCode(Image_diamond,"res/icon/Item/item_"..v[1]..".png",self)
		Text_deposit:setString(g_getBigNumString(ItemCache.getItemCount(v[1])) .."/"..g_getBigNumString(v[2]))

		if ItemCache.getItemCount(v[1]) < v[2] then
			Text_deposit:setColor(cc.c3b(255,0,0))
		end	
	end


	if not self.needLvText then 
		self.needLvText = g_createRichLabelByCopy(self.nodes.Text_tips, g_getStrById(3926))
	end	
	if self._args.lv ~= 0 then
		self.needLvText:setString(string.format(g_getStrById(3905), self._args.lv))
	else
		if supportVehicleCache.info.reform_luck == 0 then
			self.needLvText:setString(string.format(g_getStrById(3903),data.Probability/100 .."%"))
		else
			self.needLvText:setString(string.format(g_getStrById(3903),math.min((supportVehicleCache.info.reform_luck + data.Probability),10000)/100 .."%"))	
		end	
	end	
	-- self.nodes.Text_tips:setString()
	self.Button_exchange = g_seekWidgetByName(self._root,"Button_exchange",handler(self,self.helpReform))
	self.Button_exchange.consume = data.u_Consume
	if self._args.isgray then
		g_gray(self.Button_exchange)
	else
		g_disGray(self.Button_exchange)
	end	
	local nextData = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level + 1)
	local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
	effect:addTo(Panel_help_effect_1)
	effect:setScale(0.5)
	effect:setPosition(Panel_help_effect_1:getContentSize().width/2,Panel_help_effect_1:getContentSize().height/2)
	effect:setAnimation(0,"holdon",true)


	local effect  = GameEffect.createEffect(self,4,nextData.ModelID,nil,nil,false,false)
	effect:addTo(Panel_help_effect_2)
	effect:setPosition(Panel_help_effect_2:getContentSize().width/2,Panel_help_effect_2:getContentSize().height/2)
	effect:setAnimation(0,"holdon",true)
	effect:setScale(0.5)


	self.nodes.Text_help_name_1:setString(data.s_Name)
	self.nodes.Text_help_name_2:setString(nextData.s_Name)



	-- local skills = data.u_Skill1
	local skills = {data.u_Skill1[2],nextData.u_Skill1[2]}
	for i=1,2 do
		if skills[i] then
			local panel = self.nodes["Panel_help_skill_"..i]:show()
			dump(skills[i])
			local islock = nil 
			local isHide = false
			
			if supportVehicleCache.info.reform_level == 0 and i == 1 then
				islock = 1
				isHide = true
			end	
			local skill = Skill:create({skillId = skills[i],isHide = isHide,isLock =islock ,leftLv = true})
			panel:addChild(skill)
			-- local skill = Skill:create({skillId = skills[i],isHide = true,isLock = islock})
			-- panel:addChild(skill)
			local Text_skill_name = g_seekWidgetByName(panel,"Text_skill_name")
			Text_skill_name:setString(skill:skillName())
		else
			self.nodes["Panel_help_skill_"..i]:hide()
		end	
	end
end

function UIMyHeroHelpExchange:helpReform(sender)
	for i,v in ipairs(sender.consume) do
		if ItemCache.getItemCount(v[1]) < v[2] then
			g_showItemNotEnough(v[1])
			return
		end	
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_SUPPORTVEHICLE_REFORM_REQ)
end
function UIMyHeroHelpExchange:showHelpItemGetAwary( sender )
	g_showItemNotEnough(sender.configid)
end
function UIMyHeroHelpExchange:onMessage( msgid,reader )
	if msgid == msg_pb.MSGID_SUPPORTVEHICLE_INFO_RESP and reader.returncode == 0 then
		
	elseif msgid == msg_pb.MSGID_SUPPORTVEHICLE_STRENG_RESP	 and reader.returncode == 0 then
		
	elseif 	msgid == msg_pb.MSGID_SUPPORTVEHICLE_REFORM_RESP and reader.returncode == 0 then
		-- if supportVehicleCache.isReformSec then
		-- 	local effect  = GameEffect.createEffect(self,4,242,nil,function (  )
				
				
		-- 	end,true,false)
		-- 	effect:addTo(self.nodes.Panel_effect)
		-- 	effect:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
		-- 	effect:setAnimation(0,"animation_2",false)
			
		-- else
		-- 	local effect  = GameEffect.createEffect(self,4,242,nil,function (  )
		-- 		if supportVehicleCache.info.reform_luck == 0 then
		-- 			self.needLvText:setString(string.format(g_getStrById(3903),data.Probability/100 .."%"))
		-- 		else
		-- 			self.needLvText:setString(string.format(g_getStrById(3903),math.min((supportVehicleCache.info.reform_luck + supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level).Probability),10000)/100 .."%"))	
		-- 		end	
		-- 	end,true,false)
		-- 	effect:addTo(self.nodes.Panel_effect)
		-- 	effect:setPosition(self.nodes.Panel_effect:getContentSize().width/2,self.nodes.Panel_effect:getContentSize().height/2)
		-- 	effect:setAnimation(0,"animation_1",false)
			
		-- end	
		g_openDlgWithName("UIMyHeroHelpSuccess",nil,{luck = supportVehicleCache.isReformSec})
		self:delayFunc(function (  )
			self:close()
		end)
	end	
end

return UIMyHeroHelpExchange