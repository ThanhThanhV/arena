local UIRemSkinBuy = class("UIRemSkinBuy",ActBase)

function UIRemSkinBuy:uiInit()
	self.csbPath = "res/ccs/UIRemSkinBuy.csb"
	self:createNode()
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.goPay))
	self.Text_buy = g_seekWidgetByName(self._root,"Text_buy")
	self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.look))
	self.Panel_att = {}
	self.Image_bg = g_seekWidgetByName(self._root,"Image_bg")
	self.Image_bg_1 = g_seekWidgetByName(self._root,"Image_bg_1")
	-- g_loadTextureByCode(self.Image_bg,"res/images/UIRemSkinBuy/remskinbuy_435031_1.png")
	for i=1,3 do
		self.Panel_att[i] = g_seekWidgetByName(self._root,"Panel_att_"..i)
	end
	self.Text_last_time = g_seekWidgetByName(self._root,"Text_last_time")
	g_seekWidgetByName(self._root,"Text_time_des"):setString(g_getStrById(402))
end

function UIRemSkinBuy:drawUI()
	-- self.data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1025, 15)
	-- self.heroId = self.data.rule[1].condition[2]
	local configid = self.data.rule[1].award[1].configid
	local skinId = g_tab("TAB_Item",configid,"u_SkinID")[1]
	local HeroId = g_tab('TAB_Skin',skinId, 'HeroId')
	local baseInfo = LocalData.getHeroBaseInfo(HeroId, g_tab("TAB_Hero",HeroId,'InitialStar'))
	self.ListView_reward:removeAllChildren()
	g_loadTextureByCode(self.Image_bg,"res/images/UIRemSkinBuy/remskinbuy_"..baseInfo.RoleShapesID..g_tab('TAB_Skin',skinId, 's_ModelId')..".png",self)
	g_loadTextureByCode(self.Image_bg_1,"res/images/UIRemSkinBuy/remskinbuy_bg_"..baseInfo.RoleShapesID..g_tab('TAB_Skin',skinId, 's_ModelId')..".png",self)
	self.ListView_reward:removeAllChildren()
	for i,v in ipairs(self.data.rule[1].award) do
		local item = self.Panel_item:clone()
		local data = {}
		data.configid = v.configid
		data.count = v.count
		local nitem = G_ItemAll:icon({configid = v.configid,netData = data})
		item:addChild(nitem)
		self.ListView_reward:pushBackCustomItem(item)
		g_showItemTips(item,{configid = v.configid})
	end
	-- self.skinId = g_tab("TAB_Item",1530,"u_SkinID")[1]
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
	local payData = RechargeCache.getRechargeDataByChargeid(self.data.rule[1].condition[2])
	self.Text_buy:setString(g_getChannelPaypriceByPaydata(payData))
	self.Button_buy.data = payData
	if self.data.rule[1].condition[1] <= self.data.rule[1].progress then
        g_gray(self.Button_buy)
    end
end

function UIRemSkinBuy:goPay(sender)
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
    g_payFunc(args)
end

function UIRemSkinBuy:look()
    g_openDlgWithName('UIMyHeroSkinMax', DlgManager._border, {Max = true, skinid = self.skinId,heroid = g_tab("TAB_Skin", self.skinId, 'HeroId')})
end

function UIRemSkinBuy:update()
	if g_server_time >= self.data.endtime then
		self.Text_last_time:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.Text_last_time:setString(str)
	end
end
function UIRemSkinBuy:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
		if reader.returncode == 0 then
			if reader.gmid == self.gmid then
				g_gray(self.Button_buy)
			end

		end	
	
	end
end
return UIRemSkinBuy