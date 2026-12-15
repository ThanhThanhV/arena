local UIMyHeroFavorGiftTips = class("UIMyHeroFavorGiftTips",UIBase)


function UIMyHeroFavorGiftTips:onInit()
	self.csbPath = "res/ccs/UIMyHeroFavorGiftTips.csb"
	self:createNode()
	self.configid = self._args.configid
	
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	self.Text_name = g_seekWidgetByName(self._root,"Text_name")
	self.Text_hero_favor = g_seekWidgetByName(self._root,"Text_hero_favor")
	self.LoadingBar_hero = g_seekWidgetByName(self._root,"LoadingBar_hero")
	self.Text_hero_num = g_seekWidgetByName(self._root,"Text_hero_num")
	self.ListView_level = g_seekWidgetByName(self._root,"ListView_level")
	self.Panel_level = g_seekWidgetByName(self._root,"Panel_level")
	self:drawUI()
end


-- TAB_Describe[3672] = {"需要羁绊值:%s/%s"}
-- TAB_Describe[3673] = {"羁绊值%s级"}

function UIMyHeroFavorGiftTips:drawUI()
	local favorInfo = FavorCache.getHeroInfo(self.configid)
	local nitem = G_ItemAll:icon({configid = self.configid})
	self.Panel_hero:addChild(nitem)

	self.Text_name:setString(g_tab("TAB_Hero",self.configid,"s_Name"))
	self.Text_hero_favor:setString(string.format(g_getStrById(3673),favorInfo.favorabilitylv))
	self.Text_hero_num:setString(favorInfo.favorability.."/"..g_tab("TAB_HeroFavorLv",favorInfo.favorabilitylv,"Favour"))
	self.LoadingBar_hero:setPercent(100*favorInfo.favorability/g_tab("TAB_HeroFavorLv",favorInfo.favorabilitylv,"Favour"))


	for i,v in ipairs(g_tabSrc("TAB_HeroFavorLv")) do
		if v.DropID ~= 0 then
			local Panel_level = self.Panel_level:clone()
			local Text_level_num = g_seekWidgetByName(Panel_level,"Text_level_num")
			local Text_level = g_seekWidgetByName(Panel_level,"Text_level")
			local Text_tips = g_seekWidgetByName(Panel_level,"Text_tips")
			local Panel_reward = g_seekWidgetByName(Panel_level,"Panel_reward",handler(self,self.getReward))
			Panel_reward.configid = v.id
			local Image_got = g_seekWidgetByName(Panel_level,"Image_got")
			if (i==1) then
				Text_tips:setString(g_getStrById(517))
			else
				Text_tips = g_createRichLabelByCopy(Text_tips,"")
				local Favour = g_tab("TAB_HeroFavorLv",i-1,"Favour")
				if favorInfo.favorability  >= Favour then
					Text_tips:setString(string.format(g_getStrById(3672), favorInfo.favorability,Favour))
				else
					Text_tips:setString(string.format(g_getStrById(3718), favorInfo.favorability,Favour))
				end
			end
			Text_level:setString(v.s_Desc)
			Text_level_num:setString(string.format(g_getStrById(3673),v.id))

			local dropInfo = g_getRewardByDropId(v.DropID)[1]
			if dropInfo then
				local nitem = G_ItemAll:icon(dropInfo)
				Panel_reward:addChild(nitem)
			end
			if g_isFinishByIndex(favorInfo.getaward,v.id) then
				Image_got:show()
			else
				Image_got:hide()
			end

			if not self:checkCanGetReward(v.id) and dropInfo then
				g_showItemTips(Panel_reward,{configid = dropInfo.configid })
			end
			Panel_level.configid = i
			self.ListView_level:pushBackCustomItem(Panel_level)	

			UIBase:addSingleReddot(Panel_reward,0,0,function ( ... )
				return self:checkCanGetReward(v.id)
			end)

		end
	end
end

function UIMyHeroFavorGiftTips:checkCanGetReward(index)
	local favorInfo = FavorCache.getHeroInfo(self.configid)
	return favorInfo.favorabilitylv >= index and not g_isFinishByIndex(favorInfo.getaward,index) 
end

function UIMyHeroFavorGiftTips:updateAllCells()
	local favorInfo = FavorCache.getHeroInfo(self.configid)
	for i,v in ipairs(self.ListView_level:getItems()) do
		local Image_got = g_seekWidgetByName(v,"Image_got")
		local Panel_reward = g_seekWidgetByName(v,"Panel_reward")
		if g_isFinishByIndex(favorInfo.getaward,v.configid) then
			Image_got:show()
		else
			Image_got:hide()
		end

		UIBase:addSingleReddot(Panel_reward,0,0,function ( ... )
			return self:checkCanGetReward(v.configid)
		end)

	end
end

function UIMyHeroFavorGiftTips:getReward(sender)
	local favorInfo = FavorCache.getHeroInfo(self.configid)
	if sender.isGet then
		return
	end	
	if favorInfo.favorabilitylv < sender.configid and g_isFinishByIndex(favorInfo.getaward,sender.configid) then
		return
	end
	if g_isFinishByIndex(favorInfo.getaward,sender.configid) then
		return
	end
	sender.isGet = true
	local reader = favour_pb.MSG_FAVOUR_GET_AWARD_REQ()
	reader.configid = self.configid
	reader.awardid = sender.configid
	NetWorkManager.sendMsg(msg_pb.MSGID_FAVOUR_GET_AWARD_REQ,reader)
	-- self:close()
end

function UIMyHeroFavorGiftTips:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FAVOUR_GET_AWARD_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			self:updateAllCells()
		end
	end
end

return UIMyHeroFavorGiftTips