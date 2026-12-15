local UIMyHeroFavorGift = class("UIMyHeroFavorGift",UIBase)


function UIMyHeroFavorGift:onInit()
	self.csbPath = "res/ccs/UIMyHeroFavorGift.csb"
	self:createNode()

	self.configid = self._args.configid

	self.heroInfo = FavorCache.getHeroInfo(self.configid)
	self.herodata = LocalData.getHeroBaseInfo(self.configid, g_tab("TAB_Hero", self.configid, 'InitialStar'))
	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openHelp))
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Image_hero = g_seekWidgetByName(self._root,"Image_hero")
	self.Button_all = g_seekWidgetByName(self._root,"Button_all",handler(self,self.showPage))
	self.Button_all.index = 5
	self.Button_1 = g_seekWidgetByName(self._root,"Button_1",handler(self,self.showPage))
	self.Button_1.index = 1
	self.Button_2 = g_seekWidgetByName(self._root,"Button_2",handler(self,self.showPage))
	self.Button_2.index = 2
	self.Button_3 = g_seekWidgetByName(self._root,"Button_3",handler(self,self.showPage))
	self.Button_3.index = 3
	self.Button_4 = g_seekWidgetByName(self._root,"Button_4",handler(self,self.showPage))
	if self.Button_4 then
		self.Button_4.index = 4
	end
	if GameUserDefault.getString(g_player.id.."heroFavorGift") ~= "" and GameUserDefault.getString(g_player.id.."heroFavorGift") == "1" then
        self.isAll = true
    end
	self.CheckBox_send = g_seekWidgetByName(self._root,"CheckBox_send",handler(self,self.isAllSend))
	self.CheckBox_send:setSelected(self.isAll)
	if self.isAll then
        self.isAutoSend = 1
    else
      	self.isAutoSend = 0
    end
	self.Panel_send_effect = g_seekWidgetByName(self._root,"Panel_send_effect")
	self.Button_send = g_seekWidgetByName(self._root,"Button_send",handler(self,self.sendGift))
	self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
	self.Text_hero_name:setString(g_tab("TAB_Hero", self.configid, 's_Name'))
	self.ButtonPages = {self.Button_all,self.Button_1,self.Button_2,self.Button_3,self.Button_4}
	self.Panel_gift_item = g_seekWidgetByName(self._root,"Panel_gift_item")
	self.ListView_gift = g_seekWidgetByName(self._root,"ListView_gift")
	self.Text_favor_level = g_seekWidgetByName(self._root,"Text_favor_level")
	g_loadTextureByCode(self.Image_hero,"res/icon/HeroSee/herosee_"..self.herodata.RoleShapesID..".png",self)
	self.Panel_send_up = g_seekWidgetByName(self._root,"Panel_send_up"):hide()
	self.Text_favor_num = g_seekWidgetByName(self._root,"Text_favor_num")
	self.LoadingBar_favor = g_seekWidgetByName(self._root,"LoadingBar_favor")
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
	self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
	self.Text_chat = g_seekWidgetByName(self._root,"Text_chat")
	self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.lookHero))
	g_seekWidgetByName(self._root,"Image_name_bg",handler(self,self.lookHero))

	self.nodes.Panel_main:hide()
	self:addTouchEventListenerWithType(self.nodes.Image_hero, handler(self, self.clickHero))

	self:addReddot(self.__cname, self.Button_look, -5, -5, function ( ... )
		return FavorCache.canGetReward(self.configid)
	end, 1)
    self:showReddot()

	self.lastFavorability = 0
	self:updateFaverInfo()

	self:giftAttrList()
	
	self:showPage(self.Button_all)
end

function UIMyHeroFavorGift:isAllSend()
	 self.isAll = not self.isAll
    if self.isAll then
        self.isAutoSend = 1
        GameUserDefault.setString(g_player.id.."heroFavorGift","1")
    else
      	self.isAutoSend = 0
      	GameUserDefault.setString(g_player.id.."heroFavorGift","0")
    end
end

function UIMyHeroFavorGift:clickHero()
	if not self.nodes.Panel_main:isVisible() then
		self.nodes.Panel_main:show()
		self.nodes.Text_guide_name:setString(g_tab("TAB_Hero", self.configid, 's_Name'))
		local u_Send = g_tab("TAB_HeroFavorGift",self.configid,"u_Click")
		self.nodes.Text_guide_des:setString(u_Send[math.random(#u_Send)])
		self.nodes.Panel_gift:hide()
	else
		self.nodes.Panel_main:hide()
		self.nodes.Panel_gift:show()
	end
end

function UIMyHeroFavorGift:lookHero( ... )
	if socket.gettime() -  g_last_receivekeep > 4 then
		return
	end
	g_openDlgWithName("UIMyHeroFavorGiftTips",nil,{configid = self.configid})
end

-- TAB_Describe[3682] = {"那我就收下了~"}
-- TAB_Describe[3683] = {"谢谢，我很喜欢。"}
-- TAB_Describe[3684] = {"那我就不客气了。"}
-- TAB_Describe[3685] = {"这是我的一点心意，希望你会喜欢。"}
-- TAB_Describe[3686] = {"礼尚往来，请务必收下。"}
-- TAB_Describe[3687] = {"我可不会白拿你的东西。"}

function UIMyHeroFavorGift:updateFaverInfo( ... )
	self.Text_favor_level:setString(self.heroInfo.favorabilitylv)
	self.Text_favor_num:setString(self.heroInfo.favorability.."/"..g_tab("TAB_HeroFavorLv",self.heroInfo.favorabilitylv,"Favour"))
	self.LoadingBar_favor:setPercent(100*self.heroInfo.favorability/g_tab("TAB_HeroFavorLv",self.heroInfo.favorabilitylv,"Favour"))
end

function UIMyHeroFavorGift:showPage(sender)
	local datas = {}
	for i,v in ipairs(g_tabSrc("TAB_HeroFavorItem")) do
		if 5 == sender.index then
			table.insert(datas,v.id)
		elseif v.ShowType == sender.index then
			table.insert(datas,v.id)
		end
	end


	for i,v in ipairs(self.ButtonPages) do
		if sender.index == v.index then
			v:setBright(false)
		else
			v:setBright(true)
		end
	end
	-- local args = {
	-- 	    parentUI = self, -- 父节点
	-- 	    listView = self.ListView_gift, -- 列表
	-- 	    num = 1, --每行多少列
	-- 	    datas = datas, --所有数据
	-- 	    item = self.Panel_gift_item, -- 需要多次创建的控件
	-- 	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	-- 	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	-- 	    itemAction = nil, -- 控件效果 有默认的
	-- 	    parentLayer = nil, -- 默认参数 可以不传
	-- 	    boder = nil, -- 默认参数 可以不传 会自动计算
	-- 	    index = nil, -- 默认参数 可以不传 默认从1 开始
	-- 	    haveAction = nil, -- 是否要动画
	-- 	    showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	-- 	}
	-- g_createListViewItemNew(args)
	self.ListView_gift:stopAllActions()
	self.ListView_gift:removeAllChildren()
	self.ListView_gift.cells = {}

	local index = 0
	if not self.first then
		for i,v in ipairs(datas) do
			if ItemCache.getItemCount(v) > 0 then
				self.selectConfigid = v
				break
			end 
		end
		self.first = true
	end
	if not self.selectConfigid then
		self.selectConfigid = datas[1]
	end
	g_createListViewItemWidth(self.ListView_gift,self.ListView_gift,1,datas,self.Panel_gift_item,handler(self,self.updateItem))


	for i,v in ipairs(datas) do
		if v == self.selectConfigid then
			index = i
			break
		end 
	end
	if index ~= 0 then
		self.ListView_gift:jumpToPercentHorizontal(100*(index-1)/#datas)
	end
end

function UIMyHeroFavorGift:giftAttrList()
	local datas = {}
	local sendone
	for i,v in ipairs(g_tabSrc("TAB_HeroFavorItem")) do
		local num,maxNum = self:getCount(v.id)	
		if num > 0 and #v.u_Attributes > 0 and #v.u_Attributes[1] > 0 then
			for ii,vv in ipairs(v.u_Attributes) do
				if not datas[vv[1]] then
					datas[vv[1]] = 0
				end
				datas[vv[1]] = datas[vv[1]] + vv[2] * math.min(num, maxNum)
			end
			sendone = true
		end
	end
	if not sendone then
		self.nodes.Panel_add_att:hide()
		return
	end
	self.nodes.Panel_add_att:show()
	local attlist = {}
	for k,v in pairs(datas) do
		table.insert(attlist, {k= k,v = v})
	end
	table.sort( attlist, function(a, b)
		if a.k ~= b.k then
			return a.k < b.k
		end
	end )
	self.nodes.ListView_add_att:removeAllChildren()
	for i,v in ipairs(attlist) do
		local Panel_att = self.nodes.Panel_att:clone()
		local attstr = ""
		if g_tab("TAB_Attribute",v.k,"Percent")  == 1 then
		 	attstr = v.v
		else
		 	attstr = (v.v / 100) .."%"
		end
		local Text_att = g_seekWidgetByName(Panel_att, 'Text_att')
		Text_att:setString(g_tab("TAB_Attribute",v.k,"s_Describe"))
		local Text_att_num = g_seekWidgetByName(Panel_att, 'Text_att_num')
		Text_att_num:setString('+'..attstr)
		self.nodes.ListView_add_att:pushBackCustomItem(Panel_att)
	end
end

function UIMyHeroFavorGift:getCount(itemId)
	for i,v in ipairs(self.heroInfo.itemSend) do
	-- print("==========",v.configid,itemId)
		if v.configid == itemId then
			return v.num,v.maxNum
		end
	end
	
end

function UIMyHeroFavorGift:updateItem(item)
	if not item then
		return
	end
	local Panel_item = g_seekWidgetByName(item,"Panel_item")
	Panel_item:removeAllChildren()
	local nitem = G_ItemAll:icon({configid = item.data})
	local Image_icon = g_seekWidgetByName(nitem,"Image_icon")
	local Image_bg = g_seekWidgetByName(nitem,"Image_bg")
	local Text_num  = g_seekWidgetByName(nitem,"Text_num")
	local Text_sendnum = g_seekWidgetByName(item,"Text_sendnum")
	local num,maxNum = self:getCount(item.data)	
	if maxNum == 9999 or maxNum == 0 then
		Text_sendnum:setString("")
	else
		Text_sendnum:setString(num.."/"..maxNum)
	end
	if ItemCache.getItemCount(item.data) == 0 then
		Text_num:setString("")
	else
		Text_num:setString(ItemCache.getItemCount(item.data))
	end
	if ItemCache.getItemCount(item.data) > 0 then
		g_disGray(Image_icon)
		g_disGray(Image_bg)
	else
		g_gray(Image_icon)
		g_gray(Image_bg)
	end
	local Image_select = g_seekWidgetByName(item,"Image_select")
	if self.selectConfigid == item.data then
		Image_select:show()
	else
		Image_select:hide()
	end
	Panel_item.configid = item.data
	UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.selectItem))
 	Panel_item:addChild(nitem) 

end

function UIMyHeroFavorGift:selectItem(sender)
	print(sender.configid, self.selectConfigid)
	if sender.configid == self.selectConfigid then
		g_showItemTips(Panel_reward,{configid = self.selectConfigid })
  
            if g_manager:find("UITipsItem") then
                local UITipsItem = g_openDlgWithNameMore("UITipsItem",DlgManager._tips,{configid =self.selectConfigid})
                UITipsItem.moreUIType = 5792421
            else
                g_openDlgWithName("UITipsItem",DlgManager._tips,{configid =self.selectConfigid})
            end    


		return
	end
	self.selectConfigid = sender.configid
	for i,v in ipairs(self.ListView_gift.cells) do
		local Image_select = g_seekWidgetByName(v,"Image_select")
		if v then
			if self.selectConfigid == v.data then
				Image_select:show()
			else
				Image_select:hide()
			end
		end
	end
end

function UIMyHeroFavorGift:updateAllCells( ... )
	for i,v in ipairs(self.ListView_gift.cells) do
		if v then
			self:updateItem(v)
		end
	end
end

function UIMyHeroFavorGift:openHelp( ... )
	g_openDlgWithName("UIRule",nil,{96})
end


function UIMyHeroFavorGift:sendGift(sender)
	if not self.selectConfigid then
		return
	end
	
	if ItemCache.getItemCount(self.selectConfigid) == 0 then
		g_showTipsById(3675)
		return
	end
	local favorinfo = FavorCache.getHeroInfo(self.configid)

	local num , max = self:getCount(self.selectConfigid)
	if max == 0 then
		g_showTipsById(3711)
		return
	end
	if num >= max then
		g_openDlgWithName("UISureAgain"):setData( g_getStrById(3677),handler(self,self.sureSend),nil,0)
		return
	end

	if self.sendPro then
		return
	end
	self.sendPro = true
	self.lastFavorability = FavorCache.getHeroInfo(self.configid).favorability
	self.lastcharm = FavorCache.charm
	local reader = favour_pb.MSG_FAVOUR_SEND_PROP_REQ()
	reader.configid = self.selectConfigid
	reader.heroid = self.configid
	reader.isAutoSend = self.isAutoSend
	print(self.isAutoSend," ==========")
	NetWorkManager.sendMsg(msg_pb.MSGID_FAVOUR_SEND_PROP_REQ, reader)
end

function UIMyHeroFavorGift:sureSend( ... )
	if self.sendPro then
		return
	end
	self.sendPro = true
	self.lastcharm = FavorCache.charm
	self.lastFavorability = FavorCache.getHeroInfo(self.configid).favorability

	local reader = favour_pb.MSG_FAVOUR_SEND_PROP_REQ()
	reader.heroid = self.configid
	reader.configid = self.selectConfigid
	reader.isAutoSend = self.isAutoSend
	print(self.isAutoSend," ==========")
	NetWorkManager.sendMsg(msg_pb.MSGID_FAVOUR_SEND_PROP_REQ, reader)
end

function UIMyHeroFavorGift:effectEndFunc( ... )
	self.Panel_send_up:hide()
	self.ListView_att:removeAllChildren()
end

function UIMyHeroFavorGift:sendBack(reader)
	self.Panel_send_up:show()
	local u_Send = g_tab("TAB_HeroFavorGift",self.configid,"u_Receive")
	local random = math.random(1,#u_Send)
	self.Text_chat:setString(g_getStrById(u_Send[random]))

	self.Panel_send_effect:removeAllChildren()

	local effect = GameEffect.createEffect(self,4,220,nil,handler(self,self.effectEndFunc),false)
	effect:setPosition(self.Panel_send_effect:getContentSize().width/2,self.Panel_send_effect:getContentSize().height)
	effect:setAnimation(0,"animation",false)
	effect:addTo(self.Panel_send_effect)

	local addFav = FavorCache.getHeroInfo(self.configid).favorability - self.lastFavorability


	self.ListView_att:removeAllChildren()
	local Panel_att = self.Panel_att:clone()
	local Text_att = g_seekWidgetByName(Panel_att,"Text_att")
	local Text_att_num = g_seekWidgetByName(Panel_att,"Text_att_num")
	Text_att:setString(g_getStrById(3628))
	Text_att_num:setString("+"..addFav)
	print("=======",Panel_att)
	self.ListView_att:addChild(Panel_att)

	if FavorCache.charm - self.lastcharm >0 then
		local Panel_att = self.Panel_att:clone()
		local Text_att = g_seekWidgetByName(Panel_att,"Text_att")
		local Text_att_num = g_seekWidgetByName(Panel_att,"Text_att_num")
		Text_att:setString(g_getStrById(3662))
		Text_att_num:setString("+"..FavorCache.charm - self.lastcharm)
		print("=======",Panel_att)
		self.ListView_att:addChild(Panel_att)
	end

	for i,v in ipairs(reader.attribute) do
		print('=======',v.id)
		local Panel_att = self.Panel_att:clone()
		local Text_att = g_seekWidgetByName(Panel_att,"Text_att")
		local Text_att_num = g_seekWidgetByName(Panel_att,"Text_att_num")
		
		local attData = g_tab("TAB_Attribute",v.id)
		Text_att:setString(attData.s_Describe)
		
		if attData.Percent == 1 then
			Text_att_num:setString("+"..v.value)
		else
			Text_att_num:setString("+"..math.floor(v.value/100) .. "%")
		end
		-- Text_att_num:setString("+"..FavorCache.charm - self.lastcharm)
		print("=======",Panel_att)
		self.ListView_att:addChild(Panel_att)
	end
	if #reader.award > 0 then
		printLog(award)
		self.haveSendBackGift = true
		g_openDlgWithName("UIMyHeroFavorReturn",nil,{configid = self.configid,award = reader.award})
	else
		self.haveSendBackGift = false
	end
	self:updateFaverInfo()
	self:updateAllCells()
end

function UIMyHeroFavorGift:needShowUpUI()
	if self.needShowUp then
		g_openDlgWithName("UIMyHeroFavorGiftUp",DlgManager._border,{oldfavour = self.oldfavour,newfavour = self.newfavour})
		self:updateFaverInfo()
		self.needShowUp = false
	end
end

function UIMyHeroFavorGift:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FAVOUR_SEND_PROP_RESP then
		printLog(reader)
		self.sendPro = false
		if reader.returncode == 0 then
			self:sendBack(reader)
			self:giftAttrList()
		end
	elseif msgId == msg_pb.MSGID_FAVOUR_UP_RESP then
		if reader.returncode == 0 then
			self.needShowUp = true
			self.oldfavour = reader.oldfavour
			self.newfavour = reader.newfavour
			if not self.haveSendBackGift then
				self.needShowUp = false
				g_openDlgWithName("UIMyHeroFavorGiftUp",DlgManager._border,{oldfavour = self.oldfavour,newfavour = self.newfavour})
			end
		end
	end
end

return UIMyHeroFavorGift