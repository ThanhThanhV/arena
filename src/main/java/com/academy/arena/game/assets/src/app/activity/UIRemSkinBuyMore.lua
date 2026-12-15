local UIRemSkinBuyMore = class("UIRemSkinBuyMore",ActBase)

function UIRemSkinBuyMore:uiInit()
	self.csbPath = "res/ccs/UIRemSkinBuyMore.csb"
	self:createNode()
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.goPay))
	self.Text_buy = g_seekWidgetByName(self._root,"Text_buy")
	self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.look))
	self.Panel_att = {}
	self.Image_bg = g_seekWidgetByName(self._root,"Image_bg")
	self.Image_bg_1 = g_seekWidgetByName(self._root,"Image_bg_1")
	for i=1,3 do
		self.Panel_att[i] = g_seekWidgetByName(self._root,"Panel_att_"..i)
	end
	self.Text_last_time = g_seekWidgetByName(self._root,"Text_last_time")
	g_seekWidgetByName(self._root,"Text_time_des"):setString(g_getStrById(402))
	self:addTouchEventListenerWithType(self.nodes.Button_right, handler(self, self.flippage))
	self:addTouchEventListenerWithType(self.nodes.Button_left, handler(self, self.flippage))
	self.nodes.Panel_bg:addTouchEventListener(handler(self, self.touchHandler))
	self.nodes.Panel_bg_0:addTouchEventListener(handler(self, self.touchHandler))
end

function UIRemSkinBuyMore:touchHandler(sender,_type)
	if _type == TOUCH_EVENT_BEGAN then
		sender.initTouchPos = sender:getTouchBeganPosition()
		sender.initPos = cc.p(sender:getPosition())
		self.movepad = 0

	elseif _type == TOUCH_EVENT_MOVED then
		local touchPos = sender:getTouchMovePosition()
		local movex = sender.initPos.x + (touchPos.x - sender.initTouchPos.x)
		if touchPos.x - sender.initTouchPos.x > 0 and touchPos.x - sender.initTouchPos.x < self.nodes.Panel_bg_0:getContentSize().width then
			if self.selectindex > 1 then
				sender:setPositionX(movex)
				if sender == self.nodes.Panel_bg then
					self.nodes.Panel_bg_0:setPositionX(movex - self.nodes.Panel_bg_0:getContentSize().width)
					self:loadimage(self.selectindex - 1, self.nodes.Image_bg_0)
				else
					self.nodes.Panel_bg:setPositionX(movex - self.nodes.Panel_bg_0:getContentSize().width)
					self:loadimage(self.selectindex - 1, self.nodes.Image_bg)
				end
				self.movepad = -1
			end
		elseif touchPos.x - sender.initTouchPos.x < 0 and touchPos.x - sender.initTouchPos.x > - self.nodes.Panel_bg_0:getContentSize().width then
			if self.selectindex < #self.data.rule then
				sender:setPositionX(movex)
				if sender == self.nodes.Panel_bg then
					self.nodes.Panel_bg_0:setPositionX(movex + self.nodes.Panel_bg_0:getContentSize().width)
					self:loadimage(self.selectindex + 1, self.nodes.Image_bg_0)
				else
					self.nodes.Panel_bg:setPositionX(movex + self.nodes.Panel_bg_0:getContentSize().width)
					self:loadimage(self.selectindex + 1, self.nodes.Image_bg)
				end
				self.movepad = 1
			end
		end
		
	elseif _type == TOUCH_EVENT_ENDED then
		self:selectSkin({index = self.selectindex + self.movepad})
		
	elseif _type == TOUCH_EVENT_CANCELED then
		self:selectSkin({index = self.selectindex + self.movepad})
	end
end

function UIRemSkinBuyMore:loadimage(index, texture)
	if texture.tindex ~= index then
		texture.tindex = index
		local rule = self.data.rule[index]
		local configid = rule.award[1].configid
		local skinId = g_tab("TAB_Item",configid,"u_SkinID")[1]
		local HeroId = g_tab('TAB_Skin',skinId, 'HeroId')
		local baseInfo = LocalData.getHeroBaseInfo(HeroId, g_tab("TAB_Hero",HeroId,'InitialStar'))
		g_loadTextureByCode(texture,"res/images/UIRemSkinBuy/remskinbuy_"..baseInfo.RoleShapesID..g_tab('TAB_Skin',skinId, 's_ModelId')..".png",self)
	end
end

function UIRemSkinBuyMore:flippage(sender)
	if not self.ismoving then
		local createaction = function(nodes, sacel)
			for i,node in ipairs(nodes) do
				node:runAction(cc.Sequence:create(
					cc.MoveBy:create(0.3, cc.p(node:getContentSize().width * sacel, 0)),
					cc.CallFunc:create(function ()
						if i == 2 then
							self.ismoving = nil
							self:selectSkin({index = self.selectindex})
						end
					end)
				))
			end
		end
		local texture
		if self.selectindex % 2 == 1 then
			self.nodes.Panel_bg:setPositionX(0)
			if sender == self.nodes.Button_left then
				self.nodes.Panel_bg_0:setPositionX(-self.nodes.Panel_bg_0:getContentSize().width)
			else
				self.nodes.Panel_bg_0:setPositionX(self.nodes.Panel_bg_0:getContentSize().width)
			end
			texture = self.nodes.Image_bg_0
		else
			self.nodes.Panel_bg_0:setPositionX(0)
			if sender == self.nodes.Button_left then
				self.nodes.Panel_bg:setPositionX(-self.nodes.Panel_bg:getContentSize().width)
			else
				self.nodes.Panel_bg:setPositionX(self.nodes.Panel_bg:getContentSize().width)
			end
			texture = self.nodes.Image_bg
		end
		if sender == self.nodes.Button_right then
			if self.selectindex < #self.data.rule then
				self:loadimage(self.selectindex + 1, texture)
				createaction({self.nodes.Panel_bg, self.nodes.Panel_bg_0}, -1)
				self.selectindex = self.selectindex + 1
				self.ismoving = true
			end
		elseif sender == self.nodes.Button_left then
			if self.selectindex > 1 then
				self:loadimage(self.selectindex - 1, texture)
				createaction({self.nodes.Panel_bg, self.nodes.Panel_bg_0}, 1)
				self.selectindex = self.selectindex - 1
				self.ismoving = true
			end
		end
	end
end

function UIRemSkinBuyMore:drawUI()
	if self.singleDraw then
		self.singleDraw = nil
		for i,v in ipairs(self.nodes.ListView_heroskin:getItems()) do
			if v.index == self.selectindex then
				self:selectSkin(v, true)
				break
			end
		end
		return
	end
	self.nodes.ListView_heroskin:removeAllChildren()
	for i,rule in ipairs(self.data.rule) do
		local Panel_btn = self.nodes.Panel_btn:clone()
		local Image_skinicon = g_seekWidgetByName(Panel_btn, 'Image_skinicon')
		local Button_heroskin = g_seekWidgetByName(Panel_btn, 'Button_heroskin')
		local configid = rule.award[1].configid
		local skinId = g_tab("TAB_Item",configid,"u_SkinID")[1]
		local HeroId = g_tab('TAB_Skin',skinId, 'HeroId')
		local baseInfo = LocalData.getHeroBaseInfo(HeroId, g_tab("TAB_Hero",HeroId,'InitialStar'))
		g_loadTextureByCode(Image_skinicon, 'res/icon/HeroRoundHead/heroroundhead_'..baseInfo.RoleShapesID..g_tab('TAB_Skin',skinId, 's_ModelId')..'.png', self)
		self.nodes.ListView_heroskin:pushBackCustomItem(Panel_btn)
		Panel_btn.index = i
		Panel_btn:onTouch(function(event)
	    	if event.name == "began" then
    			AudioUtils.playButtonEffect()
    			Panel_btn:setScale(1.1)
	    	elseif event.name == "ended" then
	    		Panel_btn:setScale(1)
	    	elseif event.name == "cancelled" then
				Panel_btn:setScale(1)
	    	end
			if event.name == "ended" then
				self:selectSkin(Panel_btn, true)
	    	end
	    end)
		Button_heroskin:setTouchEnabled(false)
		if i == 1 then
			self:selectSkin(Panel_btn, true)
		end
	end
	if #self.data.rule <= 4 then
		self.nodes.ListView_heroskin:setTouchEnabled(false)
		self.nodes.ListView_heroskin:setPositionX(self.nodes.ListView_heroskin:getPositionX() + (4- #self.data.rule) * self.nodes.Panel_btn:getContentSize().width / 2)
	end
end

function UIRemSkinBuyMore:selectSkin(sender, touch)
	if self.ismoving then
		return
	end
	self.selectindex = sender.index
	if self.selectindex == 1 then
		self.nodes.Button_left:hide()
	else
		self.nodes.Button_left:show()
	end
	if self.selectindex == #self.data.rule then
		self.nodes.Button_right:hide()
	else
		self.nodes.Button_right:show()
	end
	for i,v in ipairs(self.nodes.ListView_heroskin:getItems()) do
		local Image_grey = g_seekWidgetByName(v, 'Image_grey')
		if sender.index == v.index then
			Image_grey:hide()
		else
			Image_grey:show()
		end
	end
	self.nodes.Panel_bg:setPositionX(0)
	self.nodes.Panel_bg_0:setPositionX(0)
	local rule = self.data.rule[sender.index]
	local configid = rule.award[1].configid
	local skinId = g_tab("TAB_Item",configid,"u_SkinID")[1]
	local HeroId = g_tab('TAB_Skin',skinId, 'HeroId')
	local baseInfo = LocalData.getHeroBaseInfo(HeroId, g_tab("TAB_Hero",HeroId,'InitialStar'))
	self.ListView_reward:removeAllChildren()
	g_loadTextureByCode(self.nodes.Image_bg,"res/images/UIRemSkinBuy/remskinbuy_"..baseInfo.RoleShapesID..g_tab('TAB_Skin',skinId, 's_ModelId')..".png",self)
	g_loadTextureByCode(self.nodes.Image_bg_0,"res/images/UIRemSkinBuy/remskinbuy_"..baseInfo.RoleShapesID..g_tab('TAB_Skin',skinId, 's_ModelId')..".png",self)
	g_loadTextureByCode(self.Image_bg_1,"res/images/UIRemSkinBuy/remskinbuy_bg_"..baseInfo.RoleShapesID..g_tab('TAB_Skin',skinId, 's_ModelId')..".png",self)
	self.ListView_reward:removeAllChildren()
	for i,v in ipairs(rule.award) do
		local item = self.Panel_item:clone()
		local data = {}
		data.configid = v.configid
		data.count = v.count
		local nitem = G_ItemAll:icon({configid = v.configid,netData = data})
		item:addChild(nitem)
		self.ListView_reward:pushBackCustomItem(item)
		g_showItemTips(item,{configid = v.configid})
	end
	self.skinId = skinId
	local attribute = g_tab("TAB_Skin",self.skinId,"u_Attribute")
	for i,v in ipairs(attribute) do
		if i == 4 then
			break
		end
		local Text_basic_name = g_seekWidgetByName(self.Panel_att[i],"Text_basic_name")
		Text_basic_name:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
		local attstr = ""
		if g_tab("TAB_Attribute",v[1],"Percent")  == 1 then
		 	attstr = v[2]
		else
		 	attstr = (v[2] / 100) .."%"
		end
		local Image_att_type = g_seekWidgetByName(self.Panel_att[i],"Image_att_type")
		-- Image_att_type:loadTexture("res/icon/UIAttribute/attribute_"..v[1])
		g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
		local Text_basic_num = g_seekWidgetByName(self.Panel_att[i],"Text_basic_num")
		Text_basic_num:setString(attstr)
	end
	local payData = RechargeCache.getRechargeDataByChargeid(rule.condition[2])
	self.Text_buy:setString(g_getChannelPaypriceByPaydata(payData))
	self.Button_buy.data = payData
	if rule.condition[1] <= rule.progress then
        g_gray(self.Button_buy)
    else
    	g_disGray(self.Button_buy)
    end
    if touch then
    else
	    local listx = self.nodes.ListView_heroskin:getInnerContainer():getPositionX()
	    local itemw = self.nodes.Panel_btn:getContentSize().width
	    local iteml = self.nodes.ListView_heroskin:getItemsMargin()
	    if self.selectindex > 4 then
			self.nodes.ListView_heroskin:getInnerContainer():setPositionX(-(self.selectindex - 4) * (itemw + iteml))
		else
			self.nodes.ListView_heroskin:getInnerContainer():setPositionX(0)
		end
	end
end

function UIRemSkinBuyMore:goPay(sender)
	local info = sender.data
    local args = {
            recharId = info.product, --商品id
            productName =info.title, --商品名
            productDes =info.describe, --商品描述
            price = info.price, -- 价格
            currency =info.currency, --币种 cyn  usd
            rechargeproduct = info.rechargeproduct,
            commodityid     = info.commodityid,
        }
    self.singleDraw = true
    g_payFunc(args)
end

function UIRemSkinBuyMore:look()
    g_openDlgWithName('UIMyHeroSkinMax', DlgManager._border, {Max = true, skinid = self.skinId, heroid = g_tab("TAB_Skin", self.skinId, 'HeroId')})
end

function UIRemSkinBuyMore:update()
	if g_server_time >= self.data.endtime then
		self.Text_last_time:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.Text_last_time:setString(str)
	end
end
function UIRemSkinBuyMore:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
		if reader.returncode == 0 then
			if reader.gmid == self.gmid then
				g_gray(self.Button_buy)
			end

		end	
	
	end
end

return UIRemSkinBuyMore