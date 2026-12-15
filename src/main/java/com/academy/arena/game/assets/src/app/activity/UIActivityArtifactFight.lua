local UIActivityArtifactFight = class("UIActivityArtifactFight",UIBase)

function UIActivityArtifactFight:onInit( ... )
    self.csbPath = "res/ccs/UIActivityArtifactFight.csb"
    self:createNode()
    self.data = self._args.data
    dump(self._args)
    self.heroData = {}
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    if self.data.condition[4] == 0 then
        self.data.condition[4] = 7
    end
    self.Text_title_1 = g_seekWidgetByName(self._root,"Text_title_1")
    self.Text_title_2 = g_seekWidgetByName(self._root,"Text_title_2")
    if self.data.index > 30 then
        self.Text_title_2:show()
        self.Text_title_1:hide()
        self.Text_title_2:setString(string.format( g_getStrById(2453),self._args.data.describe ))
    else
        self.Text_title_2:hide()
        self.Text_title_1:show()    
    end
    for i,v in ipairs(g_tabSrc("TAB_ActivityChess")) do
        if v.BuildingType == self.data.condition[4]  and self._args.worldLv >= v.u_WorldLevel[1] and self._args.worldLv <= v.u_WorldLevel[2] then
            self.heroData = v
        end
    end
    dump(self.heroData)
    self.fight = 0
    self.Text_power_num = g_seekWidgetByName(self._root,"Text_power_num")
    self.ListView_hero = g_seekWidgetByName(self._root,"ListView_hero")
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_64.png",self)
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    if next(self.heroData) then
        for i,v in ipairs(self.heroData.u_Monster) do
            local item = self.Panel_item:clone()
            local monster = g_tab("TAB_Monster",v[1])
            monster.star = monster.InitialStar
            self.fight = self.fight + monster.MonsterFightValue            
            local nitem = G_ItemAll:icon({configid = v[1],netData = monster,monster = true})
            item:addChild(nitem) 
            self.nodes.ListView_hero:pushBackCustomItem(item)
        end
    end
    
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.challenge))
    self.nodes.Text_power_num:setString(self.fight)
    local rewardData = self.data.award
	local layout = nil
	local num = 4
	local boder = 0 
	self.cells = {}
	

	local rewardDataNum = #rewardData
	local needCenter = false
	if rewardDataNum < num then
		needCenter = true
	end
	local margin = self.ListView_reward:getItemsMargin()
	local allMargin = (rewardDataNum - 1)*margin
	boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*rewardDataNum)/2
	
	if needCenter then
		for i,v in ipairs(rewardData) do
			local cell = self.Panel_item:clone()
			local data = {}
			data.count = v.count
			data.configid = v.configid
			local star = v.star
            local itemData = g_tab("TAB_Item",v.configid)

			if star and star ~= 0 then
				data.star = star
            else
                data.star = itemData.Star
			end
			cell.data = data
			
			
			local nitem = G_ItemAll:icon({configid = v.configid,netData = data})
			local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_reward:getContentSize().width,self.Panel_item:getContentSize().height)
  				self.ListView_reward:addChild(layout)
			end
			cell:addChild(nitem)
			
            g_showItemTips(cell,{configid = v.configid})
			local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
  			cell:setPosition(cc.p(x,0))
			layout:addChild(cell)
		end	
	else
		g_createListViewItemWidth(self,self.ListView_reward,5,rewardData,self.Panel_item,handler(self,self.updateItem),#rewardData,nil,nil,nil,nil)
	end
    if self.data.rewardstatus ~= 0 or self.data.progress == 0 then
        g_gray(self.Button_challenge)
    end
    if self.data.rewardstatus ~= 0 then
        g_seekWidgetByName(self._root,"Text_challenge"):setString(g_getStrById(1261))
    end
end
function UIActivityArtifactFight:updateItem(item)
	
	local _root = item
	local data = table.clone(item.data)  --LUA ERROR: [string ".\protobuf.lua"]:865: star not foundstack traceback:
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
	end
	local itemData = g_tab("TAB_Item",data.configid)
	if itemData then
		-- dump(itemData.ItemType == 8001)
	
        if not data.star then
            data.star = itemData.Star
        else
            data.star = data.star	
        end
		local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
		g_seekWidgetByName(item,"Text_name"):setString(g_tab("TAB_Item",data.configid,"s_Name"))
		g_setLabelScale(g_seekWidgetByName(item,"Text_name"))
		dump(g_seekWidgetByName(item,"Text_name"):getScale())
		if nitem.Image_floorShow then
			nitem:Image_floorShow()
		end
		_root:addChild(nitem)
		if itemData.ButtonType == 4 then

		else
			g_showItemTips(_root,{configid = data.configid})
		end
		nitem:setPositionY(30)
	else
		print('奖励无配置 configid = ', data.configid)
	end


		
end
function UIActivityArtifactFight:challenge()
    -- g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = self.heroData.FightGround,line_type = 2}):changeFunc()
    -- local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
    -- reader.gmid = self._args.gmid
    -- reader.index = self.data.index
    -- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
    -- g_openDlgWithNameMore("UILine",DlgManager._ui,{
    --     _type = GameConst.FIGHT_TYPE_10001,levelData = self.heroData, 
    --     rightname = self.data.describe,
    --     line_type = 12,
    --     aviewbase = {
    --         __cname = self.__cname
    --     }
    -- }):changeFunc()
    -- self:close()
    g_openDlgWithNameMore("UILine",DlgManager._ui,{
        _type = GameConst.FIGHT_TYPE_10001,
        rightname = self.data.describe,
        line_type = 16,
        activeData = {gmid = self._args.gmid,index = self.data.index}, 
        aviewbase =  self._args.aviewbase,
        levelData = self.heroData})
    self:close()
    g_closeActivityView()
end
function UIActivityArtifactFight:onMessage(msgId,reader )
    if msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
        printLog(reader)
        if reader.award then
            
        end
        if reader.returnparam then
            
        end
        if reader.data then
            local battleData = UILine:getBattleData(reader)
            dump(battleData)
			FightCache.calFightTimes(battleData, GameConst.FIGHT_TYPE_10001, self.data.describe, g_player.name, self.data.describe, reader.award, {})
			FightCache.setBattleData(battleData,1,1)
            g_openDlgWithNameMore("UILine",DlgManager._ui,{
                _type = GameConst.FIGHT_TYPE_10001,
                line_type = 1,
                reader = reader, 
                battleData = battleData ,
                aviewbase =  self._args.aviewbase,
                levelData = self.heroData})
            self:close()
            g_closeActivityView()
        end
    end    

end
return UIActivityArtifactFight