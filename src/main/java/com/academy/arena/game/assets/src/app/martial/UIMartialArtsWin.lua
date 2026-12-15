local UIMartialArtsWin = class("UIMartialArtsWin",UIBase)

function UIMartialArtsWin:onInit()
    self.csbPath = "res/ccs/UIMartialArtsWin.csb"
    self:createNode()
    --818
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.battleData = self._args.battleData
    self.award = self.battleData.award
    if self.battleData.returncode == 1 then
        AudioUtils.playEffect('win')
    else
        AudioUtils.playEffect('lose')    
    end
    
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ)
    self.player = {g_seekWidgetByName(self._root,"Panel_player"),g_seekWidgetByName(self._root,"Panel_player_other")}
    dump(self.battleData.def)
    self.Text_data = g_seekWidgetByName(self._root,"Text_data")
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.close))
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.openMar))

    self.nodes.Panel_win_effect:removeAllChildren()
    local effect = GameEffect.createEffect(self,4,7, nil, nil, false, false)
    effect:setPosition(cc.p(self.nodes.Panel_win_effect:getContentSize().width / 2,self.nodes.Panel_win_effect:getContentSize().height / 2))
    if self.battleData.returncode == 1 then
        effect:setAnimation(0,"animation2",false)
    else
        effect:setAnimation(0,"animation_3",false)
    end
    effect:addTo(self.nodes.Panel_win_effect)
    local rank = ZoneCache.myRank - ZoneCache.lastRank
    for i,v in ipairs(self.player) do
        local Text_player_name = g_seekWidgetByName(v,"Text_player_name")
        local Text_player_rank = g_seekWidgetByName(v,"Text_player_rank")
        local Image_head = g_seekWidgetByName(v,"Image_head")
        local Image_arrow = g_seekWidgetByName(v,"Image_arrow")
        if rank == 0 then
            Image_arrow:hide()
        end
        if i==1 then
            
            Text_player_name:setString(g_player.name)
            g_setPlayerIcon(self,Image_head,g_player.configid,g_player.head_frame)
            Text_player_rank:setString(string.format( g_getStrById(818),ZoneCache.myRank ) )

        else
            if self.battleData.returncode == 1 then
                Image_arrow:loadTexture("common_210.png",1)
            end
            Text_player_name:setString(self.battleData.def.name)
            g_setPlayerIcon(self,Image_head,self.battleData.def.configid,self.battleData.def.headframe)
            dump(self.battleData.fightdata)
            if not self._args.fightdata then
                Text_player_rank:setString(string.format( g_getStrById(818),self.battleData.fightdata.rank - rank))
            else
                Text_player_rank:setString(string.format( g_getStrById(818),self._args.fightdata.rank - rank))    
            end
        end
    end

    self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showHit))
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")


    -- for i,v in ipairs(self.award) do
    --     local item = self.Panel_goods:clone()
    --     local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
    --     item:addChild(nitem)
    --     g_showItemTips(item,{configid = v.configid})
    --     self.ListView_reward:pushBackCustomItem(item)
    -- end

    local rewardData = self.award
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
	boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
	
		
		for i,v in ipairs(rewardData) do
			-- dump(v)
			local cell = self.Panel_goods:clone()
            local Text_name = g_seekWidgetByName(cell,"Text_name")
			local data = {}
			data.count = v.count
			cell.data = v
			
			local itemData = g_tab("TAB_Item",v.configid)
            Text_name:setString(itemData.s_Name)
			if itemData.ButtonType == 1 or itemData.ButtonType == 3 or itemData.ItemType == 1023 or itemData.ItemType == 5001 then
				-- body
				if not v.star then
					data.star = itemData.Star
				else
					data.star = v.star	
				end
			end
			if v.lv then
				data.lv = v.lv
			end
			local nitem = G_ItemAll:icon({configid = v.configid,netData = data})
			local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_reward:getContentSize().width,self.ListView_reward:getContentSize().height)
  				self.ListView_reward:addChild(layout)
			end
			cell:addChild(nitem)
			g_showItemTips(cell,{configid = v.configid})
			local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
  			cell:setPosition(cc.p(x,10))
			layout:addChild(cell)
		end	
	

end

function UIMartialArtsWin:openMar( ... )
    
    if g_manager:find("UIMartialArts") then
        self:close()
    else
        g_openUIBySouceType(68)
    end
end

function UIMartialArtsWin:showHit()
    g_openDlgWithName("UIFightData",nil,{notes = self.battleData.notes,leftName = g_player.name,rightName =self.battleData.def.name ,battledata = self.battleData})

end

function UIMartialArtsWin:sure()
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ)

end
function UIMartialArtsWin:onMessage(msgId,reader)
    -- if msgId == msg_pb.MSGID_ZONE_ARENA_TARGET_RESP then
    --     if reader.returncode == 0 then
    --        self:close()
    --     end
    -- end
end        
return UIMartialArtsWin