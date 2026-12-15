local UIActivityWishHeroSupreme = class("UIActivityWishHeroSupreme",ActBase)

function UIActivityWishHeroSupreme:uiInit()
	self.csbPath = "res/ccs/UIActivityWishHeroSupreme.csb"
	self:createNode()
	self.Text_time = g_seekWidgetByName(self._root,"Text_time")
	g_seekWidgetByName(self._root,"Button_look_reward",handler(self,self.lookReward))
	g_seekWidgetByName(self._root,"Button_question",handler(self,self.showdetail))
	g_seekWidgetByName(self._root,"Button_hero_preview",handler(self,self.showHero))
	g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.selectHero))
	self.CheckBox_skip = g_seekWidgetByName(self._root,"CheckBox_skip",handler(self,self.jumpAction)):hide()
	self.Button_one = g_seekWidgetByName(self._root,"Button_one",handler(self,self.callReward))
	self.Button_ten = g_seekWidgetByName(self._root,"Button_ten",handler(self,self.callReward))
	self.Text_must_reward = g_seekWidgetByName(self._root,"Text_must_reward")
	self.Image_item = g_seekWidgetByName(self._root,"Image_item")
	self.Text_score = g_seekWidgetByName(self._root,"Text_score")
	g_seekWidgetByName(self._root,"Button_add",handler(self,self.onBtnAdd))
	self.Image_one = g_seekWidgetByName(self._root,"Image_one")
	self.Image_ten = g_seekWidgetByName(self._root,"Image_ten")
	self.Text_one_1 = g_seekWidgetByName(self._root,"Text_one_1")
	self.Text_ten_1 = g_seekWidgetByName(self._root,"Text_ten_1")
	self.Text_must_reward = g_seekWidgetByName(self._root,"Text_must_reward")
	self.Text_earth_hero = g_seekWidgetByName(self._root,"Text_earth_hero")
	g_seekWidgetByName(self._root,"Image_must_bg"):hide()
	g_seekWidgetByName(self._root,"Image_small_hero",handler(self,self.selectHero))
	g_seekWidgetByName(self._root,"Text_look_reward",handler(self,self.lookReward))
	g_seekWidgetByName(self._root,"Button_play",handler(self,self.lookPlay))
	self.Image_hero = g_seekWidgetByName(self._root,"Image_hero")
	self.isFrist = false
	self.isJump = false

end

function UIActivityWishHeroSupreme:drawUI()
	self.data9020 = {}
	self.data9003 = {}
	self.data9012 = {}
	for i,v in ipairs(self.data.rule) do
		if v.ruletype == 9020 then
			if v.condition[2] == 1 then
				self.Button_one.index = 1
			else
				self.Button_ten.index = 2
			end
			table.insert(self.data9020,v)
		elseif v.ruletype == 9003 then
			table.insert(self.data9003,v)
		elseif v.ruletype == 9012 then
			table.insert(self.data9012,v)
		end
	end
	
	self.Text_one_1:setString("x" .. self.data9020[1].condition[4])
	self.Text_ten_1:setString("x" .. self.data9020[2].condition[4])
	local times = self.data9003[self.data9012[1].progress].condition[1] - self.data9003[self.data9012[1].progress].progress 
	self.Text_must_reward:setString(string.format( g_getStrById(2392), times))
	g_loadTextureByCode(self.Image_one,"res/icon/Item/item_"..g_tab("TAB_Item",self.data9020[1].condition[3],"Icon")..".png",self)
	g_loadTextureByCode(self.Image_ten,"res/icon/Item/item_"..g_tab("TAB_Item",self.data9020[1].condition[3],"Icon")..".png",self)
	local heroId = self.data9003[self.data9012[1].progress].condition[3]
	self.herodata = LocalData.getHeroBaseInfo(heroId, g_tab("TAB_Hero", heroId, 'InitialStar'))
	g_loadTextureByCode(self.Image_hero,"res/icon/HeroSee/herosee_"..self.herodata.RoleShapesID..".png",self)
	self.Image_hero:setOpacity(0)
	local fadeIn = cc.FadeIn:create(0.5)
	self.Image_hero:runAction(fadeIn)
	self.Text_earth_hero:setString(g_tab("TAB_Hero",self.data9003[self.data9012[1].progress].condition[3],"s_Name"))
	g_loadTextureByCode(self.nodes.Image_small_hero,"res/icon/ActivityWishHero/activitywishhero_"..self.herodata.RoleShapesID..".png",self)
	 -- 道具图标
	g_loadTextureByCode(self.Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",self.data9020[1].condition[3],"Icon")..".png",self)
    g_showItemTips(self.Image_item,{configid = self.data9020[1].condition[3]})
    self.Text_score:setString(ItemCache.getItemCount(self.data9020[1].condition[3]))
    -- dump(self.data)
end

function UIActivityWishHeroSupreme:lookPlay()
	g_playLocalReport(self.data9003[1].condition[3])
end

-- 显示提示
function UIActivityWishHeroSupreme:showdetail()
	g_openDlgWithName("UIRule",DlgManager._border,{nil,self.data.des})
end

-- 查看奖励
function UIActivityWishHeroSupreme:lookReward()
	g_openDlgWithName("UIActivityHeroReward",nil,{award = self.data9003[self.data9012[1].progress].award})
end

-- 预览英雄
function UIActivityWishHeroSupreme:showHero()
	local heroId = self.data9003[self.data9012[1].progress].condition[3]
	self.herodata = LocalData.getHeroBaseInfo(heroId, g_tab("TAB_Hero", heroId, 'InitialStar'))
	-- dump(self._args.aviewbase)
	local heroData = nil
	for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
		if v.HeroId == heroId and v.HandbookDisplay > 0 then
			heroData = v
		end
	end
	if not heroData then
		heroData = self.herodata
	end
	g_openDlgWithName("UIHandbook",DlgManager._ui,{single = true, selectRaceType = 1, starMod = heroData, isHide = true, allDatas = {self.herodata},aviewbase = self.aviewbase}, 9999)
	-- self:close()
	g_closeActivityView()
end

-- 选择英雄
function UIActivityWishHeroSupreme:selectHero()
	g_openDlgWithName("UIActivityHeroSelect",DlgManager._window,{data = self.data,gmid = self.gmid})
end

-- 跳过动画
function UIActivityWishHeroSupreme:jumpAction()
    self.isJump = not self.isJump
    if self.isJump then
        GameUserDefault.setString(g_player.id.."callAction","1")
    else
        GameUserDefault.setString(g_player.id.."callAction","0")    
    end
end

function UIActivityWishHeroSupreme:callReward(sender)
	-- if self.isAction then
	-- 	return
	-- end	
	-- self.isAction = true
	local reader
	if sender.index == 1 then
		if ItemCache.getItemCount(self.data9020[sender.index].condition[3]) < self.data9020[sender.index].condition[4] then
		    g_showItemNotEnough(self.data9020[sender.index].condition[3])
		    return 
		end
		reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
		reader.gmid = self.gmid
		reader.index = self.data9020[sender.index].index
	else
		if ItemCache.getItemCount(self.data9020[sender.index].condition[3]) < self.data9020[sender.index].condition[4] then
			g_showItemNotEnough(self.data9020[sender.index].condition[3])
			return
		end
		reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
		reader.gmid = self.gmid
		reader.index = self.data9020[sender.index].index
	end
	
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
	-- local effect = GameEffect.createEffect(self,4,170,nil,function ()
	-- 	-- dump(self.reader)
	-- 	-- g_award(self.reader)
	-- 	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
	-- end,false,false)
	-- effect:setAnimation(0, 'animation', false)
 -- 	effect:addTo(self.nodes.Panel_1)
 -- 	effect:setPosition(self.nodes.Panel_1:getContentSize().width/2,self.nodes.Panel_1:getContentSize().height / 2 - 100)
end

function UIActivityWishHeroSupreme:onBtnAdd()
	g_showItemNotEnough(self.data9020[1].condition[3])
end

function UIActivityWishHeroSupreme:update()
	if g_server_time >= self.data.endtime then
		self.Text_time:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.Text_time:setString(str)
	end
end

function UIActivityWishHeroSupreme:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
		-- printLog(reader)
		if reader.returncode == 0 then
			-- self.isAction = false
			g_award(reader)
			-- self.reader = reader
		end
	end
end

return UIActivityWishHeroSupreme