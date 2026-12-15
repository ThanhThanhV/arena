local UIChess = class("UIChess",UIBase)

function UIChess:onInit()
	self.csbPath = "res/ccs/UIChess.csb"
	self:createNode()

	
	g_seekWidgetByName(self._root, 'Button_back',handler(self,self.closeUI))

	-- optional uint64 playerid		    = 1;        // 玩家
    -- optional uint32 floor               = 2;        // 层数
    -- optional uint32 block               = 3;        // 块数
    -- optional uint32 flag                = 4;        // 标识 0：事件没完成，1：事件完成
    -- optional uint32 exclusive_count     = 5;        // 能选择的专属次数
    -- repeated exclusive.Exclusive exclusives   = 6;  // 专属信息
    self.Panel_chess = g_seekWidgetByName(self._root,"Panel_chess")
    self.Image_refrush = g_seekWidgetByName(self._root,"Image_refrush"):hide()
    self.Text_refrush = g_seekWidgetByName(self._root,"Text_refrush")
    self.Image_tend = g_seekWidgetByName(self._root,"Image_tend"):hide()
    self.Panel_chess_pos = self.Panel_chess:getPositionX()

    self.Panel_grid = g_seekWidgetByName(self._root,"Panel_grid")
    self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero"):hide()
    self.Panel_uni = g_seekWidgetByName(self._root,"Panel_uni"):hide()
    self.Panel_herox = self.Panel_hero:getPositionX()
	-- local effect = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid), nil, nil, false, true)
	-- local effect = GameEffect.createEffect(self,3,112021, nil, nil, false, true)
	self.Button_role = g_seekWidgetByName(self._root,"Button_role",handler(self,self.goNext))
	self.Button_unique = g_seekWidgetByName(self._root,"Button_unique",handler(self,self.openUnique))
	self.Button_up_data = g_seekWidgetByName(self._root,"Button_up_data",handler(self,self.openUpData))
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openHelp))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.openRank))
	self.Button_fund = g_seekWidgetByName(self._root,"Button_fund",handler(self,self.openFund))
	self.Text_time_tips = g_seekWidgetByName(self._root,"Text_time_tips")
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Text_number_white = g_seekWidgetByName(self._root,"Text_number_white")
	self.Text_number_red = g_seekWidgetByName(self._root,"Text_number_red")
	self.Text_number_white:setString(ChessCache.play_count.."/"..g_tab("TAB_GlobleValue",10316,"Value"))
	self.Text_number_red:setString(ItemCache.getItemCount(1123))
	self.Panel_black = g_seekWidgetByName(self._root,"Panel_black"):hide()
	self.Panel_gift_effect = g_seekWidgetByName(self._root,"Panel_gift_effect")
	self.Panel_boss_effect  = g_seekWidgetByName(self._root,"Panel_boss_effect")
	self.Panel_red_effect = g_seekWidgetByName(self._root,"Panel_red_effect")
	self.Image_dice_bg = g_seekWidgetByName(self._root,"Image_dice_bg")
	self.Panel_dice_effect = g_seekWidgetByName(self._root,"Panel_dice_effect")
	self.ListView_first_reward = g_seekWidgetByName(self._root,"ListView_first_reward")
	self.Panel_icon = g_seekWidgetByName(self._root,"Panel_icon")
	self.Button_shop = g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
	self:addReddot(self.__cname, self.nodes.Button_shop, -16, -16, ChessCache.shopReddot, 3)
	self.CheckBox_more = g_seekWidgetByName(self._root,"CheckBox_more",handler(self,self.setOneky))
	local set = GameUserDefault.getString(g_player.id.."chess_select")
	if set == "set" then
		self.CheckBox_more:setSelected(true)
	else
		self.CheckBox_more:setSelected(false)
	end
	self:addReddot(self.__cname, self.Button_fund, -16, -24, ActivityCache.reddotchessFund, 1)
	self:showReddot()

	self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.gotoBuyW))
	self.Button_add_r = g_seekWidgetByName(self._root,"Button_add_r",handler(self,self.gotoBuyR))

	self.Button_recharge = g_seekWidgetByName(self._root,"Button_recharge",handler(self,self.gotoRecharge))

	self.Text_blood = g_seekWidgetByName(self._root,"Text_blood")
	self.Panel_fight_effect = g_seekWidgetByName(self._root,"Panel_fight_effect")
	self.Panel_fight_effect.effect = GameEffect.createEffect(self,4,127,nil,nil,false,false)
	self.Panel_fight_effect.effect:setPosition(self.Panel_fight_effect:getContentSize().width/2,self.Panel_fight_effect:getContentSize().height/2)
	self.Panel_fight_effect.effect:setAnimation(0,"animation",true)
	self.Panel_fight_effect.effect:addTo(self.Panel_fight_effect)

	self.heroPos = {}
	for i=1,17 do
		self.heroPos[i] = cc.p(g_seekWidgetByName(self._root,"Panel_grid_"..i):getPosition())
	end
	local Value =  g_tab("TAB_GlobleValue",10318,"Value")
	if ChessCache.info.floor>= Value then
		self.CheckBox_more:show()
	else
		self.CheckBox_more:hide()
	end
	

	self.Image_lights = {}
	for i = 2,16 do 
		local Image_light = g_seekWidgetByName(self._root,"Image_light_"..i):hide()
		Image_light.index = i
		self.Image_lights[i] = Image_light
	end
	self.lastBlock = ChessCache.info.block
	self.Text_title = g_createRichLabelByCopy(self.Text_title,"")
	self.Text_title:setString(string.format(g_getStrById(3585),ChessCache.info.floor))
	self:drawFirstReward()
	local effect = GameEffect.createEffect(self,3,g_Modelid(g_player.modelid), nil, nil, false, true)
    effect:setScale(0.4)
    effect:setPosition(cc.p(self.Panel_hero:getContentSize().width / 2, 0))
    effect:setAnimation(0,"holdon",true)
    effect:addTo(self.Panel_hero)
    self.Panel_hero.effect = effect
    self._actions:play("chess_open",false)
    if ChessCache.info.block ~= 1 then
    	NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_OPEN_BOX_REQ)
    end
    self:updateExclucount()
end

function UIChess:closeUI( ... )
	if ChessCache.info.block ~= 1 then
    	NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_OPEN_BOX_REQ)
    end
    self:close()
end

function UIChess:openShop( ... )
	-- self:showReddot()
	PushManager.push()
	-- g_openDlgWithName("UIChessShop")
	g_openDlgWithName("UIShopCentre",DlgManager._ui,{3,nil,39})
end

function UIChess:gotoRecharge( ... )
	g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4, aviewbase = aviewbase},9999)
end

function UIChess:setOneky( ... )
	print("=[====self.CheckBox_more:isSelected()======",self.CheckBox_more:isSelected())
	if self.CheckBox_more:isSelected() then
		GameUserDefault.setString(g_player.id.."chess_select","")
	else
		GameUserDefault.setString(g_player.id.."chess_select","set")
	end
end

function UIChess:openRank( ... )
	g_openDlgWithName("UIChessRank")
end

function UIChess:getCanbuyCount( ... )
	
    local tqData = {}
    for i,v in ipairs(RechargeCache.giftlist) do
        if v.rechargetype == 4 then
            local sort = 0
            for k,m in ipairs(g_tabSrc("TAB_ActivityChargegift")) do
                if v.giftid == 22007 then
                    tqData = v
                end
            end
        end
    end

    if g_server_time <= tqData.surplustime then
    	print("========g_getVipData====",g_getVipData(60005,8).u_Configure[1] + g_getVipCount(60005),ChessCache.buy_count)
    	return g_getVipData(60005,8).u_Configure[1] + g_getVipCount(60005)
    end
    return g_getVipCount(60005)
end

function UIChess:gotoBuyW( ... )

	print("self:getCanbuyCount()",self:getCanbuyCount())
	if self:getCanbuyCount() - ChessCache.buy_count == 0 then
		-- g_openTips("达到购买上限")
		g_showTipsById(3632)
		return
	end

	if ChessCache.buy_count >= g_tab("TAB_GlobleValue",10316,"Value") then
		g_showTipsById(3647)
		return
	end
	g_openDlgWithName("UIShopBuy", nil, {
    	costid = 8002,
    	s_Name = g_tab("TAB_Item",1123,"s_Name"),
    	price = g_tab("TAB_GlobleValue",10320,"Value") or 300,
    	buy_count = ChessCache.buy_count,
    	max_buy = self:getCanbuyCount(),
    	itemId = 1524,
    	from = 'UIChess'
    })

end

function UIChess:openFund( ... )
	g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1048,picture = 26, nolimit= {activityid = 1048,picture = 26}},9999)
end

function UIChess:gotoBuyR( ... )
	print("跳转活动")
	-- g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1048,picture = 26, nolimit= {activityid = 1048,picture = 26}},9999)
	if g_is_ios_check then
		return
	end
	g_openDlgWithName("UIActivityExtraChess",DlgManager._window,{data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 4)})
end

function UIChess:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{94})
end


function UIChess:openUpData( ... )
	g_openDlgWithName("UIChessResultList")
end

function UIChess:openUnique( ... )	
	g_openDlgWithName("UIChessHero"):setNotAc()
end

function UIChess:goNext(notCheck)
	if ChessCache.info.block == 17 then
		if table.indexOf(ChessCache.info.flag,17) then
			NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_NEXT_FLOOR_REQ)				--决斗盘
			return
		end
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
		        _type = GameConst.FIGHT_TYPE_18000,
		        line_type = 1,
			})
		return
	end
	if notCheck then
	elseif self.isgoing then
		return
	end
	g_gray(self.Button_role)

	if ChessCache.play_count ==  0 and ItemCache.getItemCount(1123) == 0 then
		if  self:getCanbuyCount() - ChessCache.buy_count >0 then
			self:gotoBuyW()
			g_disGray(self.Button_role)
			return
		else
			self:gotoBuyR()
			g_disGray(self.Button_role)
			return
		end
	end
	if ChessCache.play_count > 0 then
		self.playW = true
		self.playR = false
	else
		self.playW = false
		self.playR = true
	end
	self.lastBlock = ChessCache.info.block
	self.isgoing = true
	NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_OPEN_BOX_REQ)
	NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_MOVE_REQ)				--决斗盘

end

function UIChess:playNumRandom( ... )
	self.Panel_black:show()
	self.Image_dice_bg:show()
	local treeEffect = GameEffect.createEffect(self.Panel_gift_effect,4,162,nil,function ( ... )
		self.Panel_black:hide()
		self:run()
	end,true,false)

	local dian = ChessCache.info.block - self.lastBlock
	local animationName = ""
	if self.playW then
		animationName = "white_"..dian
	else
		animationName = "red_"..dian
	end
	treeEffect:setAnimation(0,animationName,false)
	treeEffect:setPosition(self.Panel_gift_effect:getContentSize().width/2,self.Panel_gift_effect:getContentSize().height/2)
	treeEffect:addTo(self.Panel_gift_effect,1000)
	
end

function UIChess:run()
	if self.isCloseAc then
		g_showTipsById(161)
		return
	end

	if self.Panel_hero.pos == ChessCache.info.block then
		self.Panel_hero.effect:setAnimation(0,"holdon",true)

		if self.CheckBox_more:isSelected() and (ChessCache.play_count > 0 or ItemCache.getItemCount(1123) > 0  ) then
			-- self.isgoing = false
			self:goNext(true)
		else
			self.isgoing = false
			g_disGray(self.Button_role)
		end

		return
	end
	if not g_seekWidgetByName(self._root,"Panel_grid_"..self.Panel_hero.pos+1) then
		print("boss---")
		self.Panel_hero.effect:setAnimation(0,"holdon",true)
		if not self.CheckBox_more:isSelected() then
			self.isgoing = false
			g_disGray(self.Button_role)
		end
		return
	end

	local pos = cc.p(g_seekWidgetByName(self._root,"Panel_grid_"..self.Panel_hero.pos+1):getPosition())
	if self.Panel_hero.pos + 1 == 17 then
		local Panel_grid_16_1 = g_seekWidgetByName(self._root,"Panel_grid_16_1")
		pos =  cc.p(Panel_grid_16_1:getPosition())
	end
	local time = 0.5
	if self.CheckBox_more:isSelected() then
		time = 0.2
	end
	local action = cc.MoveTo:create(time,pos)
	local endFunc = cc.CallFunc:create(handler(self,self.run))
	local checFunc = cc.CallFunc:create(handler(self,self.checkHaveEvent))
	local seq = cc.Sequence:create(action,checFunc)
	self.Panel_hero:runAction(seq)
	self.Panel_hero.effect:setAnimation(0,"move",true)
	if pos.x > cc.p(g_seekWidgetByName(self._root,"Panel_grid_"..self.Panel_hero.pos):getPosition()).x then
		self.Panel_hero:setScaleX(1)
	else
		self.Panel_hero:setScaleX(-1)
	end
end

function UIChess:updateExclucount()
	if ChessCache.info.exclusive_count == 0 then
		self.Button_unique:hide()
	else
		self.Button_unique:show()
	end
end


function UIChess:checkHaveEvent()
	self.Panel_hero.pos = self.Panel_hero.pos + 1
	self.lastBlock = self.Panel_hero.pos
	if self.Panel_hero.pos > 17 then
		self.Panel_hero.pos = 17
		self.lastBlock = 17
	end
	self:showLight()
	local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
	local eventInfo = g_tab("TAB_ChessEvent",floorInfo.u_FloorPara[self.Panel_hero.pos])
	if eventInfo.EventType == 3 then 
		self:updateGe(self.Panel_hero.pos)
		self:run()
		return true
	elseif eventInfo.EventType == 666 then 
		self:updateGe(self.Panel_hero.pos)

		NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- 专属
		self.Panel_hero:stopAllActions()
		self.Panel_hero.effect:setAnimation(0,"holdon",true)
		if not self.CheckBox_more:isSelected() then
			g_openDlgWithName("UIChessHero")
			self.isgoing = false
			g_disGray(self.Button_role)
		else
			self:run()
		end
		self:updateExclucount()
		return true
	elseif eventInfo.EventType == 2 then
		print("=-========",self.Panel_hero.pos , ChessCache.info.block)
		if self.Panel_hero.pos == ChessCache.info.block then
			self.Panel_hero.effect:setAnimation(0,"holdon",true)
			if eventInfo.EventType == 2 then
				NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_OPEN_BOX_REQ)
			end
			if self.CheckBox_more:isSelected() then
				self:run()
			else
				self.isgoing = false
				g_disGray(self.Button_role)
			end
		else
			self:run()
		end
		-- self.isgoing = false
	elseif eventInfo.EventType == 999 then
		self.Panel_hero.effect:setAnimation(0,"holdon",true)
		self.isgoing = false
		g_disGray(self.Button_role)
	else
		self:updateGe(self.Panel_hero.pos)
		self:run()
	end


end

function UIChess:playActiviuni(args)
	if self.Panel_uni:isVisible() then
		return
	end

	local data = args -- {level = self.level,grade = self.grade,configid = self.configid,qua = self.qua}

	local Image_unique_item = g_seekWidgetByName(self._root,"Image_unique_item")
	local Image_unique_level = g_seekWidgetByName(self._root,"Image_unique_level")
	local Image_unique_class = g_seekWidgetByName(self._root,"Image_unique_class")

	local Text_level_num = g_seekWidgetByName(self._root,"Text_level_num")
	local Text_class_num = g_seekWidgetByName(self._root,"Text_class_num")
	g_loadTextureByCode(Image_unique_item,"res/icon/UIHeroUnique/herounique_r_"..data.configid..".png",self)
	Text_level_num:setString(data.level)
	Text_class_num:setString(data.grade)
	
	Image_unique_item:hide()
	Image_unique_level:hide()
	Image_unique_class:hide()
	self.Panel_uni:show()
	local treeEffect = GameEffect.createEffect(self.nodes.Panel_unique_lock_effect,4,212,nil,function ( ... )
		Image_unique_item:show()
		Image_unique_level:show()
		Image_unique_class:show()
		local treeEffect1 = GameEffect.createEffect(self.nodes.Panel_unique_bg_effect,4,212,nil,function ( ... )
			self.Panel_uni:hide()
			if ChessCache.info.block ~= 17 then
				self:run()
			end
		end,true,false)
		treeEffect1:setAnimation(0,"animation_3",false)
		treeEffect1:setPosition(self.nodes.Panel_unique_bg_effect:getContentSize().width/2,self.nodes.Panel_unique_bg_effect:getContentSize().height/2)
		treeEffect1:addTo(self.nodes.Panel_unique_bg_effect,1000)
	end,true,false)
	treeEffect:setAnimation(0,"animation_2",false)
	treeEffect:setPosition(self.nodes.Panel_unique_lock_effect:getContentSize().width/2,self.nodes.Panel_unique_lock_effect:getContentSize().height/2)
	treeEffect:addTo(self.nodes.Panel_unique_lock_effect,1000)

end

function UIChess:updateNextFloorEffet( ... )
	
	local effect = GameEffect.createEffect(self,4,211,nil,function ( ... )
		self._actions:play("chess_close",false)
		self:updateDrawAllUI()
		for i=1,17 do
			local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_"..i)
			Panel_grid:hide()
		end
		self.Panel_hero:hide()
	end,true,false)
	effect:setAnimation(0,"animation_3",false)
	effect:setPosition(self.Panel_hero:getContentSize().width/2,self.Panel_hero:getContentSize().height/2)
	effect:addTo(self.Panel_hero,100)

	
end


function UIChess:updateGe(index,needBack)
	local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_"..index)
	if not Panel_grid then
		return
	end
	local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
	local eventInfo = g_tab("TAB_ChessEvent",floorInfo.u_FloorPara[index])
	local Panel_eat_effect = g_seekWidgetByName(Panel_grid,"Panel_eat_effect")
	local Image_prop = Panel_grid.Image_prop
	local Image_unique = Panel_grid.Image_unique
	local Image_icon_bg = Panel_grid.Image_icon_bg
	local Image_icon = Panel_grid.Image_icon
	local Text_icon_num = Panel_grid.Text_icon_num

	if Image_prop then
		Image_prop:hide()
		Image_icon_bg:hide()
		Image_unique:hide()
		if needBack == "huanyuan" then
			Image_prop:setScale(1)
			Image_unique:setScale(1)
		end
	end
	if eventInfo.EventType == 3 then 
		g_loadTextureByCode(Image_prop,"res/icon/UIChess/chess_".. eventInfo.Resourcesid .. ".png",self)
		Image_prop:show()

		local effect = GameEffect.createEffect(self,4,211,nil,nil,true,false)
		effect:setAnimation(0,"animation_2",false)
		effect:addTo(Panel_eat_effect)
		-- 一共0.6秒 初始xy100%，0.2秒时xy各放大到110%，0.5秒xy各缩小到20%，0.6秒消失
		if needBack == "huanyuan" then
		else
			local sc1 = cc.ScaleTo:create(0.2,1.1)
			local sc2 = cc.ScaleTo:create(0.3,0.2)
			local sc3 = cc.ScaleTo:create(0.1,0.01)
			local seq = cc.Sequence:create(sc1,sc2,sc3,cc.CallFunc:create(function ( ... )
				if ChessCache.info.block >=index then
					Image_prop:hide()
				end
			end))
			Image_prop:runAction(seq)
			local str = g_tab("TAB_Attribute",eventInfo.u_EventPara[1][1],"s_Describe").."+".. (eventInfo.u_EventPara[1][2]/100).."%"
			g_openTips(g_getStrById(3617)..  str)
		end
	elseif eventInfo.EventType == 2 and eventInfo.Resourcesid == 201 then 
		if table.indexOf(ChessCache.info.flag,index) then
			Image_icon_bg:hide()
			-- local effect = GameEffect.createEffect(self,4,211,nil,nil,true,false)
			-- effect:setAnimation(0,"animation_2",false)
			-- effect:addTo(Panel_eat_effect)
		else
			Image_icon_bg:show()	
			local configid = eventInfo.u_EventPara[1][1]
			local num = eventInfo.u_EventPara[1][2]
			g_loadTextureByCode(Image_icon,"res/icon/Item/item_"  ..g_tab("TAB_Item",configid,"Icon") .. ".png",self)
			Text_icon_num:setString(num)
		end

	elseif eventInfo.Resourcesid == 202 then
		g_loadTextureByCode(Image_prop,"res/icon/UIChess/chess_".. eventInfo.Resourcesid .. ".png",self)
		Image_prop:show()
		if table.indexOf(ChessCache.info.flag,index) then
			Image_prop:hide()
			-- local effect = GameEffect.createEffect(self,4,211,nil,nil,true,false)
			-- effect:setAnimation(0,"animation_2",false)
			-- effect:addTo(Panel_eat_effect)
		end

	elseif eventInfo.EventType == 666 then
		Image_unique:show()
-- 一共0.6秒，初始xyxy100%，0.2秒时x为-80%，y为80%，坐标y上升70像素，0.4秒时xy都为60%，坐标y下降30像素，0.6秒xy为20%，透明的为0
		if needBack == "huanyuan" then
		else
			local sc1 = cc.ScaleTo:create(0.2,1.1)
			local sc2 = cc.ScaleTo:create(0.3,0.2)
			local sc3 = cc.ScaleTo:create(0.1,0.01)
			local seq = cc.Sequence:create(sc1,sc2,sc3,cc.CallFunc:create(function ( ... )
				if ChessCache.info.block >= index and Image_unique then
					Image_unique:hide()
				end
			end))
			Image_unique:runAction(seq)
		end
	elseif eventInfo.EventType == 1 then
		
	elseif eventInfo.EventType == 999 then
		local Panel_hero_boss = g_seekWidgetByName(Panel_grid,"Panel_hero_boss")
		Panel_hero_boss:removeAllChildren()
		local Panel_boss_effect = g_seekWidgetByName(self._root,"Panel_boss_effect")
		Panel_boss_effect:removeAllChildren()
		self.Panel_red_effect:removeAllChildren()
		if table.indexOf(ChessCache.info.flag,17) then
			

			local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_17")
			self.Panel_hero:setPosition(self.heroPos[17]):show()

			if not g_tab("TAB_ChessFloor",ChessCache.info.floor + 1) then
			else
				local effect = GameEffect.createEffect(self,4,66,nil,nil,false,false)
				effect:setPosition(Panel_boss_effect:getContentSize().width/2,Panel_boss_effect:getContentSize().height/2)
				effect:setAnimation(0,"animation",true)
				effect:addTo(Panel_boss_effect)
			end
		else
			local id = floorInfo.u_Monster[1][1]
			local RoleShapesID = g_tab("TAB_Monster",id,"RoleShapesID") 
			local effect = GameEffect.createEffect(self,0,RoleShapesID, nil, nil, false, true)
		    effect:setScaleX(-0.5)
		    effect:setScaleY(0.5)
		    effect:setPosition(cc.p(Panel_hero_boss:getContentSize().width / 2, 0))
		    effect:setAnimation(0,"holdon",true)
		    effect:addTo(Panel_hero_boss)


			local effect = GameEffect.createEffect(self,4,211,nil,nil,false,true)
			effect:setAnimation(0,"animation_1",true)
			effect:addTo(self.Panel_red_effect)
		end
	end
	


	
end

function UIChess:showReward(award)
	for i,v in ipairs(award) do
		local icon = g_tab("TAB_Item",v.configid,"Icon")
        local str = string.format( g_getStrById(1565),icon,v.count )
        -- local str2 = ""
        -- if g_getPlayerVipLevel() > 0 then
        --      str2 = string.format( g_getStrById(1568),g_getPlayerVipLevel() )
        -- end
        g_showListTips(str,2)
    end
end

function UIChess:updateDrawAllUI( ... )
	self.Text_number_white:setString(ChessCache.play_count.."/"..g_tab("TAB_GlobleValue",10316,"Value"))
	self.Text_number_red:setString(ItemCache.getItemCount(1123))
	self.Text_title:setString(string.format(g_getStrById(3585),ChessCache.info.floor))
	self:updateExclucount()
	local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_"..ChessCache.info.block)
	self.Panel_hero:setPosition(self.heroPos[ChessCache.info.block]):show()
	self.Panel_hero.pos = ChessCache.info.block
	local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
	for i,eventId in ipairs(floorInfo.u_FloorPara) do
		self:updateGe(i,"huanyuan")
	end
	self:drawFirstReward()
	
end

function UIChess:updateDrawAllUIWeek( ... )
	self.Text_number_white:setString(ChessCache.play_count.."/"..g_tab("TAB_GlobleValue",10316,"Value"))
	self.Text_number_red:setString(ItemCache.getItemCount(1123))
	self:updateExclucount()
	local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_"..ChessCache.info.block)
	self.Panel_hero:setPosition(self.heroPos[ChessCache.info.block]):show()
	self.Panel_hero.pos = ChessCache.info.block
	local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
	for i,eventId in ipairs(floorInfo.u_FloorPara) do
		self:updateGe(i)
	end
	self:drawFirstReward()
	
end

function UIChess:drawFirstReward( ... )
	self.ListView_first_reward:removeAllChildren()
	local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
	if not floorInfo then
		self.Image_tend:show()
		self.Button_role:hide()
		return
	else
		self.Image_tend:hide()
		self.Text_time_tips:show()
	end

	if ChessCache.info.block == 17 and not g_tab("TAB_ChessFloor",ChessCache.info.floor + 1) and table.indexOf(ChessCache.info.flag,17) then
		self.Image_tend:show()
		self.Button_role:hide()
	end
	local awardAll = g_getRewardByDropId(floorInfo.BossDropid)
	dump(awardAll)
	for i,v in ipairs(awardAll) do
        local goods = self.Panel_icon:clone()
        local goosdata = {}
        goosdata.configid = v.configid
        goosdata.count = v.itemNum
        local nitem = G_ItemAll:icon({configid = v.configid,netData = goosdata})
        goods:addChild(nitem)
        g_showItemTips(goods,{configid = v.configid})
        self.ListView_first_reward:pushBackCustomItem(goods)
    end
end

function UIChess:updateDraw( ... )
	self:showLight()
	self:updateExclucount()
	self.Text_blood:setString("x"..ChessCache.info.challenge_count)
	local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_"..ChessCache.info.block)
	self.Panel_hero:setPosition(self.heroPos[ChessCache.info.block]):show()

	local Panel_grid_16_1 = g_seekWidgetByName(self._root,"Panel_grid_16_1")
	if ChessCache.info.block == 17 then
		if table.indexOf(ChessCache.info.flag,17) then
		else
			self.Panel_hero:setPosition(cc.p(Panel_grid_16_1:getPositionX(),Panel_grid_16_1:getPositionY() - (Panel_grid_16_1:getContentSize().height - self.Panel_hero:getContentSize().height ))):show()		
		end
	end

	self.Panel_hero.pos = ChessCache.info.block
	local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
	for i,eventId in ipairs(floorInfo.u_FloorPara) do
		local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_"..i)
		local item = self.Panel_grid:clone()
		item:setPosition(0,0)
		Panel_grid:addChild(item)
		local Panel_eat_effect = g_seekWidgetByName(Panel_grid,"Panel_eat_effect")
		local Image_prop = g_seekWidgetByName(Panel_grid,"Image_prop")
		local Image_unique = g_seekWidgetByName(Panel_grid,"Image_unique")
		local Image_icon_bg = g_seekWidgetByName(Panel_grid,"Image_icon_bg")
		local Image_icon = g_seekWidgetByName(Panel_grid,"Image_icon")
		local Text_icon_num = g_seekWidgetByName(Panel_grid,"Text_icon_num")

		Panel_grid.Panel_eat_effect = Panel_eat_effect
		Panel_grid.Image_prop = Image_prop
		Panel_grid.Image_unique = Image_unique
		Panel_grid.Image_icon_bg = Image_icon_bg
		Panel_grid.Image_icon = Image_icon
		Panel_grid.Text_icon_num = Text_icon_num

		local eventInfo = g_tab("TAB_ChessEvent",eventId)
		if Image_prop then
			Image_prop:hide()
			Image_icon_bg:hide()
			Image_unique:hide()
		end
		if eventInfo.EventType == 3 then 
			g_loadTextureByCode(Image_prop,"res/icon/UIChess/chess_".. eventInfo.Resourcesid .. ".png",self)
			Image_prop:show()
		elseif eventInfo.EventType == 2 and eventInfo.Resourcesid == 201 then 
			if table.indexOf(ChessCache.info.flag,i) then
				Image_icon_bg:hide()
			else
				Image_icon_bg:show()	
				local configid = eventInfo.u_EventPara[1][1]
				local num = eventInfo.u_EventPara[1][2]
				g_loadTextureByCode(Image_icon,"res/icon/Item/item_"  ..g_tab("TAB_Item",configid,"Icon") .. ".png",self)
				Text_icon_num:setString(num)
			end
		elseif eventInfo.Resourcesid == 202 then
			g_loadTextureByCode(Image_prop,"res/icon/UIChess/chess_".. eventInfo.Resourcesid .. ".png",self)
			Image_prop:show()
			if table.indexOf(ChessCache.info.flag,i) then
				Image_prop:hide()
			end
		elseif eventInfo.EventType == 666 then
			Image_unique:show()
		elseif eventInfo.EventType == 1 then
			
		elseif eventInfo.EventType == 999 then
			local Panel_hero_boss = g_seekWidgetByName(Panel_grid,"Panel_hero_boss")
			Panel_hero_boss:removeAllChildren()

			local Panel_boss_effect = g_seekWidgetByName(self._root,"Panel_boss_effect")
			Panel_boss_effect:removeAllChildren()

			if table.indexOf(ChessCache.info.flag,17) then
				if not g_tab("TAB_ChessFloor",ChessCache.info.floor + 1) then
				else
					local effect = GameEffect.createEffect(self,4,66,nil,nil,false,false)
					effect:setPosition(Panel_boss_effect:getContentSize().width/2,Panel_boss_effect:getContentSize().height/2)
					effect:setAnimation(0,"animation",true)
					effect:addTo(Panel_boss_effect)
				end
			else
				local id = floorInfo.u_Monster[1][1]
				local RoleShapesID = g_tab("TAB_Monster",id,"RoleShapesID") 
				local effect = GameEffect.createEffect(self,0,RoleShapesID, nil, nil, false, true)
			    effect:setScaleX(-0.5)
			    effect:setScaleY(0.5)
			    effect:setPosition(cc.p(Panel_hero_boss:getContentSize().width / 2, 0))
			    effect:setAnimation(0,"holdon",true)
			    effect:addTo(Panel_hero_boss)


				local effect = GameEffect.createEffect(self,4,211,nil,nil,false,true)
				effect:setAnimation(0,"animation_1",true)
				effect:addTo(self.Panel_red_effect)
			end
		end

		if ChessCache.info.block >= i and Image_unique then
			Image_unique:hide()
			if eventInfo.EventType == 3 then
				Image_prop:hide()
			end
		end

	end
	self._actions:play("grid_open",false)
	
end

function UIChess:update( ... )
	self:updateTime()
	local x = self.Panel_hero:getPositionX()*0.8 - self.Panel_herox*0.8
	self.Panel_chess:setPositionX(self.Panel_chess_pos*0.8 - x*0.8)
end

function UIChess:updateTime( ... )
	local Text_no_open = g_seekWidgetByName(self._root,"Text_no_open")
	if not Text_no_open then
		return
	end
	local Text_role = g_seekWidgetByName(self._root,"Text_role")
	local Image_dice = g_seekWidgetByName(self._root,"Image_dice")
	local week = tonumber(os.date("%w",g_server_time))
    if week == 0 then
        week = 7
    end
    local second = tonumber(os.date("%S",g_server_time))
    local hour = tonumber(os.date("%H",g_server_time))
    local minute = tonumber(os.date("%M",g_server_time))
    local s = second + hour*60*60 + minute*60 + (week-1)*24*60*60
    
    local openTime = g_tab("TAB_GlobleValue",10313,"Value")
    local closeTime = g_tab("TAB_GlobleValue",10314,"Value")
    local od = math.floor(openTime/100)
    local oh = openTime%100
    local osend = (od-1)*24*60*60 + oh *60*60
    self.Panel_fight_effect.effect:hide()
    local cd = math.floor(closeTime/100)
    local ch = closeTime%100
    local csend = (cd-1)*24*60*60 + ch *60*60
    if s>= osend and s<=csend then
    	Text_role:show()
    	Image_dice:show()
    	Text_no_open:hide()
    	self.isCloseAc = false
    	Text_role:setPositionX(108)
    	Text_role:setString(g_getStrById(161))
    	if ChessCache.info.block == 17 then
    		Text_role:setString(g_getStrById(2853))
    		Text_role:setPositionX(142)
    		if table.indexOf(ChessCache.info.flag,17) then
    			Text_role:hide()
    			Image_dice:hide()
    			Text_no_open:show()
    			Text_no_open:setString(g_getStrById(851))
    		else
    			self.Panel_fight_effect.effect:show()
    			Image_dice:hide()
    		end
    	else
    		Text_role:setString(g_getStrById(3570))
    	end
    	self.Image_refrush:hide()
		if ChessCache.info.block == 17 and table.indexOf(ChessCache.info.flag,17) and not g_tab("TAB_ChessFloor",ChessCache.info.floor + 1) then
			self.Button_role:hide()
			self.Image_tend:show()
			self.Text_time_tips:hide()
		else
			self.Button_role:show()
		end

		local Value =  g_tab("TAB_GlobleValue",10318,"Value")
		if ChessCache.info.floor>= Value then
			self.CheckBox_more:show()
		end

   	else
   		Text_role:hide()
    	Image_dice:hide()
   		Text_no_open:show()
   		self.Image_refrush:show()
   		self.Button_role:hide()
   		self.isCloseAc = true

    	self.CheckBox_more:hide()
   		if s < osend then
	   		local time = g_getLeaveTimeH(osend - s)
	    	self.Text_refrush:setString(string.format(g_getStrById(3615),time))
	    else	    	
	    	local time = g_getLeaveTimeH(osend +7 *24* 60*60 - s )
	    	print('--------',time)
	    	self.Text_refrush:setString(string.format(g_getStrById(3615),time))
	    end
    	self.Text_time_tips:hide()
    end
	-- TAB_GlobleValue[10313] = {105,"棋盘迷宫开启时间，周时间点"}
	-- TAB_GlobleValue[10314] = {723,"棋盘迷宫结算时间，周时间点，新活动开启以前，不让投掷前进"}
end


function UIChess:actionsCallBackEventBase(event)
	local name = event:getEvent()  
	if name == "open" then
		if not self.isFirst then
			self.isFirst = true
			self:updateDraw()
			NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_OPEN_BOX_REQ)
		else
			self.Panel_hero:show()
			local effect = GameEffect.createEffect(self,4,211,nil,function ( ... )
				for i=1,17 do
					local Panel_grid = g_seekWidgetByName(self._root,"Panel_grid_"..i)
					Panel_grid:show()
				end
				self._actions:play("grid_open",false)
			end,true,false)
			effect:setAnimation(0,"animation_3",false)
			effect:setPosition(self.Panel_hero:getContentSize().width/2,self.Panel_hero:getContentSize().height/2)
			effect:addTo(self.Panel_hero,100)
		end
	elseif name == "nothing" then
		self._actions:play("chess_open",false)
	end
end

function UIChess:showLight( ... )
	print("self.lastBlock",self.lastBlock,ChessCache.info.block)
	for i,v in pairs(self.Image_lights) do
		if v.index > self.lastBlock and v.index <= ChessCache.info.block then
			v:show()
		else
			v:hide()
		end
	end
end

-- function UIChess:resetInfo( ... )
	
-- 	self:updateDrawAllUI()
-- end

function UIChess:heroQuitrun()
	if self.CheckBox_more:isSelected() then
	else
		self:run()
	end
end

function UIChess:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CHESSBOARD_INFO_RESP then
		if self.needUpdateInfo then
			-- self:updateDrawAllUI()
			self.Text_number_white:setString(ChessCache.play_count.."/"..g_tab("TAB_GlobleValue",10316,"Value"))
			self.needUpdateInfo = false
		elseif self.needUpdateWeek then
			self:updateDrawAllUI()
			self.needUpdateWeek = false
		else
			self.Text_number_white:setString(ChessCache.play_count.."/"..g_tab("TAB_GlobleValue",10316,"Value"))
			self:updateExclucount()
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_MOVE_RESP then
		if reader.returncode == 0 then
			self:showLight()
			self.Text_number_white:setString(ChessCache.play_count.."/"..g_tab("TAB_GlobleValue",10316,"Value"))
			self.Text_number_red:setString(ItemCache.getItemCount(1123))
			self:playNumRandom()
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_OPEN_BOX_RESP then
		printLog(reader)
		if reader.returncode == 0 then

			local floorInfo = g_tab("TAB_ChessFloor",ChessCache.info.floor)
			local eventInfo = g_tab("TAB_ChessEvent",floorInfo.u_FloorPara[self.Panel_hero.pos])
			if eventInfo.EventType == 2 and eventInfo.Resourcesid == 201 then 
				self:updateGe(self.Panel_hero.pos)
				self:showReward(reader.award)
			else
				self.Panel_black:show()
				self.Image_dice_bg:hide()
				local treeEffect = GameEffect.createEffect(self.Panel_dice_effect,4,69,nil,function ( ... )
					self.Panel_black:hide()
					self:updateGe(self.Panel_hero.pos)
					g_award(reader)
				end,true,false)
				treeEffect:setAnimation(0,"animation",false)
				treeEffect:setPosition(self.Panel_dice_effect:getContentSize().width/2,self.Panel_dice_effect:getContentSize().height/2)
				treeEffect:addTo(self.Panel_dice_effect,1000)
			end
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_GOBACK_RESP then
		if reader.returncode == 0 then
			self:updateDrawAllUI()
			-- self:updateNextFloorEffet()
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_CHALLENGE_RESP then
		if reader.returncode == 0 then
			if table.indexOf(ChessCache.info.flag,17) then
				self:updateGe(17)
			end
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_NEXT_FLOOR_RESP then
		if reader.returncode == 0 then
			-- self:updateDrawAllUI()
			self:updateNextFloorEffet()
			self.Text_title:setString(string.format(g_getStrById(3585),ChessCache.info.floor))
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_BUY_RESP then
		self.Text_number_white:setString(ChessCache.play_count.."/"..g_tab("TAB_GlobleValue",10316,"Value"))
		self.Text_number_red:setString(ItemCache.getItemCount(1123))
	elseif msgId == msg_pb.MSGID_ITEM_DELETE_RESP then -- 删除物品
		self.Text_number_red:setString(ItemCache.getItemCount(1123))
	elseif msgId == msg_pb.MSGID_ITEM_CREATE_RESP then -- 增加物品
		self.Text_number_red:setString(ItemCache.getItemCount(1123))
	elseif msgId == msg_pb.MSGID_ITEM_UPDATE_RESP then -- 更新物品
		self.Text_number_red:setString(ItemCache.getItemCount(1123))
	elseif msgId == msg_pb.MSGID_CHESSBOARD_ACTIVATE_RESP then
		self:updateExclucount()
	elseif msgId == msg_pb.MSGID_CHESSBOARD_REFRESH_RESP then
		self.needUpdateInfo = true
	elseif msgId == msg_pb.MSGID_CHESSBOARD_WEEK_RESET_RESP then
        self.needUpdateWeek = true
	end
end

return UIChess