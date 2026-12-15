local UIMainHomeTitle = class("UIMainHomeTitle",UIBase)

function UIMainHomeTitle:onInit()
	self.csbPath = "res/ccs/UIMainHomeTitle.csb"
	self:createNode()
	self.needhide = {
	"UIMyHero",
	"UIHandbook"
	}
	self.needshow = {
	"UIEquip",
	"UIEquipRune",
	}
	if GAME_NAME == "xiyou" then
		self.needhide = {
		"UIMyHero",
		"UIHandbook",
		"UILine",
		"UIArenaMain",
		"UICall",
		"UIResearch",
		"UILucky",
		"UIWelfareTitle",
		"UIActivityTitle",
		"UIRechargeTitle",
		"UIArena",
		"UITower",
		"UIShop",
		"UIShopCentre",
		"UIMyHero",
		"UIActivityOpenTitle",
		"UIGuildHall",
		"UIGuildCreate",
		"UIEquip",
		"UIReverse"

		}
		self.needshow = {}
	end

	self.Text_name = g_seekWidgetByName(self._root,"Text_name")
	self.Text_power_num = g_seekWidgetByName(self._root,"Text_power_num")
	self.Text_coins_num = g_seekWidgetByName(self._root,"Text_coins_num")
	self.Text_diamond_num = g_seekWidgetByName(self._root,"Text_diamond_num")
	self.Button_diamond_add = g_seekWidgetByName(self._root,"Button_diamond_add",handler(self,self.Recharge))
	self.Button_coins_add = g_seekWidgetByName(self._root,"Button_coins_add",handler(self,self.coinsAdd))
	self.LoadingBar_exp = g_seekWidgetByName(self._root,"LoadingBar_exp")
	self.Text_level_num = g_seekWidgetByName(self._root,"Text_level_num")

	self:addReddot(self.__cname, self.nodes.Button_coins_add, -14, -14, ActivityCache.reddotFreeGold, 1)
	self:addReddot(self.__cname, self.nodes.Button_diamond_add, -14, -14, ActivityCache.reddotDailyRedDot, 1)
	self:updateHeroInf()
	if not g_is_ios_check then
		self:addTouchEventListenerWithType(self.nodes.Image_head, handler(self,self.openHero))
	end
	
end

function UIMainHomeTitle:updateHeroInf()
	print('[UIMainHomeTitle] ______g_player.configid______g_player.head_frame____', g_player.configid, g_player.head_frame)
	if GAME_NAME == "xiyou" then
		self.Text_level_num:setString(g_player.lv)
	else
		self.Text_level_num:setString("Lv "..g_player.lv)
	end
	self.Text_name:setString(g_player.name)
	-- self.Text_name:setString(g_player.name)
	self.Text_power_num:setString(g_player.fightpower)
	-- self.Text_power_num:setString(g_getBigNumString(g_player.fightpower))
	self.Text_coins_num:setString(g_getBigNumString(g_player.gold))
	self.Text_diamond_num:setString(g_getBigNumString(g_player.diamond))
	self.exp = g_tab("TAB_RoleExp",g_player.lv,"Exp")
	self.LoadingBar_exp:setPercent(100 *g_player.exp/self.exp)

	-- self.nodes.Image_head:hide()
	self.nodes.Image_head_bg:hide()
	-- self.nodes.Image_head_mask:hide()
	-- local d = LocalData.getHeroBaseInfo(g_player.configid,g_tab("TAB_Hero",g_player.configid,"InitialStar"))
	-- local headimg = g_createMaskLayout('res/icon/UIMain/mainhead_bg.png', "res/icon/HeroHead/herohead_".. g_player.configid ..".png")
	-- headimg:setPosition(cc.p(self.nodes.Image_head:getPosition()))
	-- self.nodes.Image_head:getParent():addChild(headimg)
	-- self:addTouchEventListenerWithType(headimg.headImage, handler(self,self.openHero))
	-- self.headimg = headimg
	-- g_loadTextureByCode(self.nodes.Image_head, "res/icon/HeroHead/herohead_".. g_player.configid ..".png")
	self.nodes.Text_vip_num:setString('V'..g_player.vipLv)
	g_setPlayerIcon(self,self.nodes.Image_head,g_player.configid,g_player.head_frame)
	
	if g_id_card and #g_id_card >15 then
		self.age = 0
		local year = tonumber(os.date("%Y",g_server_time)) - tonumber(string.sub(g_id_card,7,10))
		local month = tonumber(os.date("%m",g_server_time)) - tonumber(string.sub(g_id_card,11,12))
		local day = tonumber(os.date("%d",g_server_time)) - tonumber(string.sub(g_id_card,13,14))
		self.age = year
		if (month == 0 and day < 0) or month < 0 then
			self.age = year - 1
		end
	end
	
end

function UIMainHomeTitle:update()
	self:show()
	if GAME_NAME == "xiyou" then
		for i,v in ipairs(self.needhide) do
			if g_manager:find(v) then
				self:hide()
			elseif g_manager:findMoreAny(v) then
				self:hide()
			end
		end
	else
		local needshow
		for i,v in ipairs(self.needshow) do
			if g_manager:find(v) then
				needshow = true
				break
			end
		end
		for i,v in ipairs(self.needhide) do
			if g_manager:find(v) and not needshow then
				self:hide()
			end
		end
	end
	g_server_time = os.time() + g_sub_time
	if self.age and self.age < 18 and tonumber(os.date("%H",g_server_time)) ~= 20 and FAXINGNAME ~= "xmt" and not self.isClose and device.platform == "ios"  then
		g_openDlgWithName("UISureAgain", DlgManager._tips):setData(g_getStrById(3262),function ( ... )
			self.isClose = true
			sdk_UserLoginOut()
		end,nil,nil,nil,nil,nil,true,true)
	end
	-- 至尊段位赛战斗倒计时
	local time
	local endTime
	if GameUserDefault.getString('fight_now_'..g_player.id) == 'true'  then
		time = g_tab("TAB_GlobleValue",10266,"Value")
	else
		time = g_tab("TAB_GlobleValue",10265,"Value")
	end
  -- and GameUserDefault.getString('issupfight_now_'..g_player.id) ~= 'true' 
	if TopCompetitionCache.matchtime and TopCompetitionCache.matchtime ~= 0 then
		endTime = time + TopCompetitionCache.matchtime
		if (endTime - g_server_time) <= 0 then			
			-- GameUserDefault.setString('issupfight_now_'..g_player.id,'true')
			TopCompetitionCache.matchtime = 0
			NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_CHALLENGE_REQ)
		end
	else
		if GameUserDefault.getString('is_reboot_'..g_player.id) ~= "false" then
			GameUserDefault.setString('is_reboot_'..g_player.id,'false')
		end
	end
end

function UIMainHomeTitle:openHero()
	g_openDlgWithName("UISpace")
	-- g_showTipsById(161)
end

function UIMainHomeTitle:coinsAdd()
	-- todo 金币增加
	-- g_showTipsById(161)
	g_openDlgWithName("UIGold")
end

function UIMainHomeTitle:Recharge( )
	--todo 充值界面
	-- g_showTipsById(161)
	-- if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
	-- 	-- g_showListTips()
	-- 	g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
	-- 	return 
	-- end
	g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end

function UIMainHomeTitle:onExit( ... )
	ChatCahe.saveLocalChatInfo()
end

function UIMainHomeTitle:onMessage(msgId,reader)
	if reader.returncode == 0 then
		if msgId == msg_pb.MSGID_TOPCOMPETITION_CHALLENGE_RESP then
			if GameUserDefault.getString('is_reboot_'..g_player.id) == 'false' then
				if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_13001) then
		            return
		        end
				local battleData = UILine:getBattleData(reader)
		        FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_13001, "", g_player.name, TopCompetitionCache.rival.actor.name, reader.award, {})
		        FightCache.setBattleData(battleData,1,1)
	            if g_manager:find("UISureAgain") then
		            g_closeDlgWithName("UISureAgain")
		        end
		        if g_manager:find("UISupremeFightNow") then 
		        	g_manager:find("UISupremeFightNow"):close()
		        end
	       
				g_openDlgWithNameMore("UILine",DlgManager._ui,{
	            _type = GameConst.FIGHT_TYPE_13001,
	            line_type = 19,
	            uifrom = nil,
	            uifromZOrder = DlgManager._ui,
	            uifromZedOrder = 9999,
	            rightname = TopCompetitionCache.rival.actor.name,
	            award = reader.award,
	            battleData = battleData
		        })
		        TopCompetitionCache.rival = {}
	       else
		       	GameUserDefault.setString('is_reboot_'..g_player.id,'false')
	       end
	       
		end
	end
end

return UIMainHomeTitle