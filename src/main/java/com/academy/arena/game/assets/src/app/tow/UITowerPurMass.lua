local UITowerPurMass = class("UITowerPurMass",UIBase)

function UITowerPurMass:onInit()
    self.csbPath = "res/ccs/UITowerPurMass.csb"
    self:createNode()
    self.data = self._args.data

    self.nodes.Text_name_speed:setString(g_getStrById(1924))
    self.nodes.Text_11:setString(g_getStrById(1924))
    local reader = tower_pb.MSG_TOWER_PURGATORY_INFO_REQ()
    if self.data then
        reader.layer = self.data.id 
    else
        reader.layer = TowerPurgatoryCache.curlayer + 1    
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_INFO_REQ,reader)

    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Text_floor = g_seekWidgetByName(self._root,"Text_floor")
    self.Text_floor:setString(self.data.s_Name)
    self.Text_recommend = g_seekWidgetByName(self._root,"Text_recommend")
    self.Text_recommend:setString(g_getStrById(472))
    self.nodes.Text_power:setString(self.data.recommendation)
    self.Text_max_speed = g_seekWidgetByName(self._root,"Text_max_speed")
    self.Text_min_fight = g_seekWidgetByName(self._root,"Text_min_fight")
    self.Panel_item_list = g_seekWidgetByName(self._root,"Panel_item_list")
    self.Panel_character = g_seekWidgetByName(self._root,"Panel_character")
    local monsterId = self.data.u_Monster[1][1]
	local monsterTabData = g_tab("TAB_Monster",monsterId)
	local animation = GameEffect.createEffect(self,0,monsterTabData.RoleShapesID,nil,nil,false)
	animation:addTo(self.Panel_character)
	animation:setScale(0.5)
	animation:setPosition(self.Panel_character:getContentSize().width/2,0)
	animation:setAnimation(0,"holdon",true)
    self.Button_challenge = g_seekWidgetByName(self._root,"Button_challenge",handler(self,self.challenge))
    self.Button_mopping = g_seekWidgetByName(self._root,"Button_mopping",handler(self,self.mopping))
    self.Button_video = g_seekWidgetByName(self._root,"Button_video",handler(self,self.playVideo))
    self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
    self.Text_raiding_cost = g_seekWidgetByName(self._root,"Text_raiding_cost")
    self.Text_raiding_cost_num = g_seekWidgetByName(self._root,"Text_raiding_cost_num")
    self.Button_raiding_cost = g_seekWidgetByName(self._root,"Button_raiding_cost",handler(self,self.mopping)):hide()
    self.Button_raiding_cost.index = 2
    self.Button_mopping.index = 1
    local u_Price = g_tab("TAB_PurchaseTimes",1,"u_Price")
	local price = u_Price[TowerPurgatoryCache.curlayer+1] or u_Price[#u_Price]
    self.price = price   
    self.Text_raiding_cost:setString(self.price)
    self.Text_raiding_cost_num:setString(g_getStrById(355))
    self.nodes.BitmapFontLabel_1:setString(string.format(g_getStrById(360),self.data.id ))
    local dropData = {}
    if self.data.id > TowerPurgatoryCache.curlayer then
        dropData = {}
        for i,v in ipairs(g_getRewardByDropId(self.data.FirstDrop)) do
            v.isFrist = true
            table.insert( dropData, v )
        end
        for i,v in ipairs(g_getRewardByDropId(self.data.ResDrop)) do
            v.isFrist = false
            table.insert( dropData, v )
        end
    else
        dropData = {}
        for i,v in ipairs(g_getRewardByDropId(self.data.ResDrop)) do
            v.isFrist = false
            table.insert( dropData, v )
        end
    end
    -- g_createListViewItemWidth(self.ListView_item,self.ListView_item,)
    g_createListViewItemWidth(self.ListView_item, self.ListView_item, 1, dropData, self.Panel_item_list, handler(self,self.updateItem), #dropData)
    
    if self.data.star ~= 3 then
        self.Button_mopping:hide()
        -- self.nodes.Text_tip:hide()
        self.Button_challenge:setPositionX(display.center.x)
        -- self.nodes.Text_tip:setPositionX(display.center.x)
    else
        if TowerPurgatoryCache.count <= 0  then
            self.Button_raiding_cost:show()
            self.Button_mopping:hide()
        else 
            self.Button_mopping:show()
            self.Button_raiding_cost:hide()
        end    
    end
end

function UITowerPurMass:setPlayer()
    if #self.loglist ~= 0 then
        if self.loglist[1] then
            self.nodes.Text_name_speed:setString(g_name_decode( self.loglist[1].name))
        end
        if self.loglist[2] then
            self.nodes.Text_11:setString(g_name_decode( self.loglist[2].name))
        else
            self.nodes.Text_11:setString(g_getStrById(473).. g_getStrById(1924) )
        end
    else
        self.nodes.Text_name_speed:setString( g_getStrById(1924) )
        self.nodes.Text_11:setString( g_getStrById(1924) )
    end
end

function UITowerPurMass:playVideo()
    if #self.loglist <=2 then
        g_openDlgWithName("UITowerVideo",DlgManager._ui,{loglist = self.loglist})
    else
        g_openDlgWithName("UITowerPurVideo",DlgManager._ui,{loglist = self.loglist,layer = self.data.id})    
    end
end

function UITowerPurMass:updateItem(item)
    local data = item.data
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local Image_13 = g_seekWidgetByName(item,"Image_13"):hide()
    if data.isFrist then
        Image_13:show()
    end
    local nitem = G_ItemAll:icon(data)
    g_showItemTips(Panel_item,{configid =data.configid })
    Panel_item:addChild(nitem)
end

function UITowerPurMass:challenge()
    -- if TowerPurgatoryCache.count == 0 then

    --     return 
    -- end
    -- local reader = tower_pb.MSG_TOWER_PURGATORY_CHALLENGE_REQ()
    -- reader.layer = self.data.id
    -- NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_CHALLENGE_REQ,reader)
    self.isChallenge = true
    if self.data.id <= TowerPurgatoryCache.curlayer and TowerPurgatoryCache.count == 0 then
        -- g_showTipsById(1991)
        local u_Price = g_tab("TAB_PurchaseTimes",1,"u_Price")
        local price = u_Price[TowerPurgatoryCache.curlayer+1] or u_Price[#u_Price]
        self.price = price   
        g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(3157), 8002, self.price, TowerPurgatoryCache.buycount),function ()
            if TowerPurgatoryCache.buycount <=0 then
                g_showTipsById(887)
                return 
            end
            local reader = tower_pb.MSG_TOWER_PURGATORY_BUY_REQ()
            reader.layer = 0
            NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_BUY_REQ,reader)	
        end,nil,1)
        return 
    end
    g_towerPurLayer = self.data.id
    g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2001,line_type = 2, uifrom = "UITowerPurgatory", uifromZOrder = DlgManager._ui,layer = self.data.id})
    self:close()

end
function UITowerPurMass:mopping(sender)
	local fuc = function()
        if TowerPurgatoryCache.buycount  > 0 then

            if self.price and   ItemCache.getItemCount(8002) < self.price   then
                g_showItemNotEnough(8002)
                return 
            end
        else
            g_showTipsById(887)
            return 
        end
        g_openDlgWithName("UISureAgain"):setData( string.format( g_getStrById(908),8002,self.price,TowerPurgatoryCache.buycount),function ()
            local reader = tower_pb.MSG_TOWER_PURGATORY_BUY_REQ()
            reader.layer = self.data.id
            self.layer = self.data.id
            NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_BUY_REQ,reader) 
        end,nil,1)
	end
    if TowerPurgatoryCache.count <= 0 then
        fuc()
    end
	if sender.index == 2 then
        fuc()
    else
        local reader = tower_pb.MSG_TOWER_PURGATORY_AUTO_REQ()
        reader.layer = self.data.id
        NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_AUTO_REQ,reader)	
	end
end

function UITowerPurMass:onMessage(msgId,reader )
    if msgId == msg_pb.MSGID_TOWER_PURGATORY_CHALLENGE_RESP then
        if reader.returncode == 0 then
            -- local data = {}
            -- if #self.startype == 0 then
            --     for i,v in ipairs(reader.award) do
            --         local award = {}
            --         award.configid = v.configid
            --         award.count = v.count
            --         table.insert( data,award )
            --     end
            -- else
            --     for i,v in ipairs(reader.award) do
            --         local award = {}
            --         award.configid = v.configid
            --         award.count = v.count
            --         table.insert( data,award )
            --     end
            -- end
            
            
            -- local battleData = UILine:getBattleData(reader)
            -- g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2001,line_type = 1,reader = reader, battleData = battleData,award = data})

        end
    elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_AUTO_RESP then
		if reader.returncode == 0 then
			printLog(reader)
            g_openDlgWithName("UIReward",DlgManager._border,reader.award)

            TowerPurgatoryCache.count = reader.count
            TowerPurgatoryCache.buycount = reader.buycount
            if TowerPurgatoryCache.count <= 0  then
                self.Button_raiding_cost:show()
                self.Button_mopping:hide()
            else 
                self.Button_mopping:show()
                self.Button_raiding_cost:hide()
            end    
        end
    elseif   msgId == msg_pb.MSGID_TOWER_PURGATORY_BUY_RESP then  
        if reader.returncode == 0 then
            if self.isChallenge then
                self.isChallenge = false
                g_towerPurLayer = self.data.id
                g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_2001,line_type = 2, uifrom = "UITowerPurgatory", uifromZOrder = DlgManager._ui,layer = self.data.id})
                self:close()
            else
                local reader = tower_pb.MSG_TOWER_PURGATORY_AUTO_REQ()
                reader.layer = self.data.id
                NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_AUTO_REQ,reader)	
            end
           
		end
    elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_INFO_RESP then  
        if reader.returncode == 0 then
            printLog(reader)
            self.loglist = {}
            for i,v in ipairs(reader.loglist) do
                local data = {}
                data.playerid                = v.playerid
                data.name                    = v.name
                data.lv                      = v.lv
                data.headframe               = v.headframe
                data.headid                  = v.headid
                data.modelid                 = v.modelid
                data.fightpower              = v.fightpower
                data.battleid                = v.battleid
                data.create_time             = v.create_time
                table.insert( self.loglist, data )

            end
            self.startype = {}
            for i,v in ipairs(reader.startype) do
                local type = v
                table.insert( self.startype, type )
            end
            for i,v in ipairs(self.data.u_StarType) do
           
                local text = g_seekWidgetByName(self._root,"Text_cond_"..i)
                local grayStar = g_seekWidgetByName(self._root,"Image_star_dark_"..i)
                local lightStar = g_seekWidgetByName(self._root,"Image_star_light_"..i)
                local type = v
                local typeData = g_tab("TAB_PurgatoryTask",type)
                if type == 1 then
                    text:setString(typeData.s_Describe)
                else
                    text:setString(string.format( typeData.s_Describe,typeData.Progress ))
                end
                if table.indexOf(self.startype,type) then
                    lightStar:show()
                    grayStar:hide()
                else
                    lightStar:hide()
                    grayStar:show()
                end

                
            end
            self:setPlayer()
        end    
    end
end
return UITowerPurMass