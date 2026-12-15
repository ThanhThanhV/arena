local UIActivityDuelCard = class("UIActivityDuelCard",ActBase) 

function UIActivityDuelCard:uiInit()
	self.csbPath = "res/ccs/UIActivityDuelCard.csb"
	self:createNode()
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Panel_duel = g_seekWidgetByName(self._root,"Panel_duel")
	self.Panel_cards = {}
	for i=1,5 do
		local Panel_duel = self.Panel_duel:clone()
		UIBase:addTouchEventListenerWithType(Panel_duel,handler(self,self.changeType))

		local card = g_seekWidgetByName(self._root,"Panel_card_"..i,handler(self,self.changeType))
		Panel_duel:setPosition(0,0)
		card.index = i
		Panel_duel.index = i
		card:addChild(Panel_duel)
		table.insert(self.Panel_cards,Panel_duel)
	end
end

function UIActivityDuelCard:drawUI()
	self:changeType({index = self.selectPage or 1})
end

function UIActivityDuelCard:changeType(sender)
	for i,v in ipairs(self.Panel_cards) do
		local Image_select = g_seekWidgetByName(v,"Image_select"):hide()
		local Image_out = g_seekWidgetByName(v,"Image_out"):hide()
		if i == sender.index then
			Image_select:show()

		else
			Image_select:hide()
		end
		local award = self.data.rule[i].award
		local lastNum = #award
		local localcard = award[#award].configid
		local item = g_tab('TAB_Item', localcard)
		local Text_name = g_seekWidgetByName(v, 'Text_name')
		Text_name:setString(g_tab('TAB_Item', localcard, 's_Name'))
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"obt") then
			g_setLabelScale(Text_name)
		end
		-- if localcard.NameType == 1 then
		-- 	Text_name:setFontSize(16)
		-- end
		local Image_duel_card = g_seekWidgetByName(v, 'Image_duel_card')
		g_loadTextureByCode(Image_duel_card, 'res/icon/UIDuelCard/duelcard_role_'..item.Icon..'.png', self)
		local Text_tips = g_seekWidgetByName(v, 'Text_tips')
		Text_tips:setString(string.format(g_getStrById(3391), g_tab("TAB_DuelCard",item.CardId,"s_Features") ))
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"obt") then
			g_setLabelScale(Text_tips)
		end
		local Image_level = g_seekWidgetByName(v, 'Image_level')
		g_loadTextureByCode(Image_level,"res/icon/UIDuelCard/duelcard_rank_"..item.Quality..".png",self)
		local Panel_star = g_seekWidgetByName(v, 'Panel_star')
		for i=1,5 do
			if i <= item.Star then
				g_seekWidgetByName(v,"Image_star_"..i):show()
			else
				g_seekWidgetByName(v,"Image_star_"..i):hide()
			end
		end
		if self.data.rule[i].condition[1] <= self.data.rule[i].progress then
	        Image_out:show()
	    end
	    v:onTouch(function(event)
		if event.name == "began" then
    		if not self.touchTime then
    			self.touchTarget = localcard
    			self.touchTime = g_now_time()
    		end
			AudioUtils.playButtonEffect()
    	elseif event.name == "cancelled" then
    		self.touchTime = nil
    	elseif event.name == "ended" then
    		self.touchTime = nil
    		self:changeType(event.target)
    	end
	end)
		-- local Panel_duel_card_effect = g_seekWidgetByName(v, 'Panel_duel_card_effect')
		-- if localcard.Quality >= 5 then
		--  	local effect  = GameEffect.createEffect(self,4,193,nil,nil,false,false)
	 --        effect:addTo(Panel_duel_card_effect)
	 --        effect:setPosition(Panel_duel_card_effect:getContentSize().width/2,Panel_duel_card_effect:getContentSize().height/2 )
	 --        effect:setAnimation(0,"animation_2",true) 
		-- end
		local Image_duel_bg = g_seekWidgetByName(v, 'Image_duel_bg')
		g_loadTextureByCode(Image_duel_bg, 'res/icon/UIDuelCard/duelcard_'..item.Quality..'.png', self)
		
	end
	self.selectPage = sender.index
	self:upDateList({index = sender.index})
end

function UIActivityDuelCard:upDateList(sender)
	local data = self.data.rule[sender.index]
	-- dump(data)
	self.nodes.Text_mission:setString(data.describe)
	self.nodes.ListView_item:stopAllActions()
	self.nodes.ListView_item:removeAllChildren()
    self.nodes.Text_mission:setString(data.describe)
    self.nodes.Button_get:hide()
    local payData = RechargeCache.getRechargeDataByChargeid(data.condition[2])
    self.nodes.Button_go.data = payData
    self.nodes.Button_go.buydata = data
    self.nodes.Text_go:setString(g_getChannelPaypriceByPaydata(payData) )
    -- self.nodes.Text_14:setString(string.format( "%s%s", g_getCoinCharacterByCoin(payData), data.condition[4] ))
    self.nodes.Text_progress:setString(string.format(g_getStrById(969),data.condition[1] - data.progress ))
    UIBase:addTouchEventListenerWithType(self.nodes.Button_go,handler(self,self.goPay))
    self.nodes.Button_go.index = sender.index
    g_disGray(self.nodes.Button_go)
    if data.condition[1] <= data.progress then
        g_gray(self.nodes.Button_go)
    end
    self.nodes.ListView_item:stopAllActions()
    self.nodes.ListView_item:removeAllChildren()
    for i_,v_ in ipairs(data.award) do
        local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
        local item = self.nodes.Panel_item:clone()
        item:addChild(nitem)
        g_showItemTips(item,{configid = v_.configid})
        self.nodes.ListView_item:pushBackCustomItem(item)
    end
end

function UIActivityDuelCard:goPay(sender)
    local info = sender.data
    self.index = sender.index
    local args = {
            recharId = info.product, --商品id
            productName =info.title, --商品名
            productDes =info.describe, --商品描述
            price = info.price, -- 价格
            currency =info.currency, --币种 cyn  usd
            rechargeproduct = info.rechargeproduct,
            commodityid     = info.commodityid,
        }
    g_payFunc(args)
end

function UIActivityDuelCard:update()
	if self.data then
		local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.nodes.Text_time:setString(str)
	    
	   
	    if self.data.endtime < g_server_time then
	        self.nodes.Text_time:setString(g_getStrById(1841))
	    end
	end

	if self.touchTime and g_now_time() - self.touchTime > 1 then
		self.touchTime = nil
		g_openDlgWithName("UITipsDuelCard",DlgManager._tips, {data = {configid = self.touchTarget}, hidetabs = true})
	end

end

function UIActivityDuelCard:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
        	-- self:upDateList({index = self.selectPage})
        end
    end

end

return UIActivityDuelCard
